import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/addons_engine/addon_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// A playable source returned by a stream addon.
class StreamSource {
  const StreamSource({
    required this.addonName,
    this.url,
    this.infoHash,
    this.externalUrl,
    this.name,
    this.description,
    this.headers = const {},
  });

  factory StreamSource.fromJson(JsonMap json, String addonName) {
    final hints = jsonMap(json['behaviorHints']);
    final proxy = jsonMap(hints?['proxyHeaders']);
    final request = jsonMap(proxy?['request']) ?? const <String, dynamic>{};
    final headers = <String, String>{};
    for (final entry in request.entries) {
      final value = jsonString(entry.value);
      if (value != null) headers[entry.key] = value;
    }
    return StreamSource(
      addonName: addonName,
      url: jsonString(json['url']),
      infoHash: jsonString(json['infoHash']),
      externalUrl: jsonString(json['externalUrl']),
      name: jsonString(json['name']),
      description: jsonString(json['description']) ?? jsonString(json['title']),
      headers: headers,
    );
  }

  final String addonName;
  final String? url;
  final String? infoHash;
  final String? externalUrl;
  final String? name;
  final String? description;
  final Map<String, String> headers;

  /// Only direct HTTP(S) sources are played in-app.
  bool get isPlayable {
    final u = url;
    return u != null && (u.startsWith('http://') || u.startsWith('https://'));
  }

  String get unsupportedReason {
    if (infoHash != null) return tr('Torrent — não suportado nesta versão');
    if (externalUrl != null) return tr('Link externo — não suportado');
    return tr('Formato não suportado');
  }
}

/// Streams found by one addon (or the error it returned).
class AddonStreams {
  const AddonStreams(this.addon, this.streams, [this.error]);

  final InstalledAddon addon;
  final List<StreamSource> streams;
  final String? error;
}

