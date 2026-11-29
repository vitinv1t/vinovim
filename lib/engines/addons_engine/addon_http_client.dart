import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_models.dart';
import 'package:vinovim/engines/media_engine/addon_subtitle_loader.dart';
import 'package:vinovim/engines/addons_engine/stream_models.dart';

import 'package:vinovim/engines/addons_engine/addon_models.dart';
import 'package:vinovim/engines/addons_engine/addon_transport_urls.dart';
import 'package:vinovim/core/i18n/i18n.dart';

final addonHttpClientProvider =
    Provider<AddonHttpClient>((ref) => AddonHttpClient(ref.watch(httpClientProvider)));

class AddonException implements Exception {
  const AddonException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// HTTP client for the VINOVIM addon protocol (manifest + JSON resources).
class AddonHttpClient {
  AddonHttpClient(this._http);

  final http.Client _http;
  static const Duration _timeout = Duration(seconds: 15);

  Future<JsonMap> _get(Uri uri) async {
    final http.Response res;
    try {
      res = await _http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw AddonException(tr('O addon demorou demasiado a responder.'));
    } on http.ClientException catch (e) {
      throw AddonException(tr('Sem ligação ao addon ({error}).', {'error': e.message}));
    }
    if (res.statusCode != 200) {
      throw AddonException(tr('O addon respondeu com o erro {code}.', {'code': res.statusCode}));
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true));
    } on FormatException {
      throw AddonException(tr('Resposta do addon inválida.'));
    }
    final map = jsonMap(decoded);
    if (map == null) throw AddonException(tr('Resposta do addon inválida.'));
    return map;
  }

  Future<AddonManifest> fetchManifest(String manifestUrl) async {
    final json = await _get(Uri.parse(manifestUrl));
    try {
      return AddonManifest.fromJson(json);
    } on FormatException catch (e) {
      throw AddonException(e.message);
    }
  }

  Future<List<MetaPreview>> catalog(
    InstalledAddon addon,
    ManifestCatalog catalog, {
    int skip = 0,
    String? genre,
    String? search,
  }) async {
    final extra = <String, String>{
      'search': ?search,
      'genre': ?genre,
      if (skip > 0) 'skip': '$skip',
    };
    final json = await _get(
      AddonTransportUrls.resource(addon.baseUrl, 'catalog', catalog.type, catalog.id, extra: extra),
    );
    return jsonMaps(json['metas'])
        .map((m) => MetaPreview.fromJson(m, fallbackType: catalog.type))
        .where((m) => m.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<MetaDetail?> meta(InstalledAddon addon, String type, String id) async {
    final json = await _get(AddonTransportUrls.resource(addon.baseUrl, 'meta', type, id));
    final meta = jsonMap(json['meta']);
    return meta == null ? null : MetaDetail.fromJson(meta, fallbackType: type);
  }

  Future<List<StreamSource>> streams(InstalledAddon addon, String type, String id) async {
    final json = await _get(AddonTransportUrls.resource(addon.baseUrl, 'stream', type, id));
    return jsonMaps(json['streams'])
        .map((s) => StreamSource.fromJson(s, addon.manifest.name))
        .toList(growable: false);
  }

  Future<List<SubtitleSource>> subtitles(InstalledAddon addon, String type, String id) async {
    final json = await _get(AddonTransportUrls.resource(addon.baseUrl, 'subtitles', type, id));
    return jsonMaps(json['subtitles'])
        .map(SubtitleSource.fromJson)
        .where((s) => s.url.isNotEmpty)
        .toList(growable: false);
  }
}
