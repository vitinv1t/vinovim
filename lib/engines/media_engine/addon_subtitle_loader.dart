import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/addons_engine/addon_http_client.dart';
import 'package:vinovim/engines/addons_engine/addon_repository.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_repository.dart';

/// An external subtitle file.
class SubtitleSource {
  const SubtitleSource({required this.url, required this.lang, this.id});

  factory SubtitleSource.fromJson(JsonMap json) => SubtitleSource(
        id: jsonString(json['id']),
        url: jsonString(json['url']) ?? '',
        lang: jsonString(json['lang']) ?? 'und',
      );

  final String? id;
  final String url;
  final String lang;
}

/// External subtitles from every subtitle addon (failures are skipped).
final subtitlesProvider =
    FutureProvider.autoDispose.family<List<SubtitleSource>, MetaKey>((ref, key) async {
  final addons = await ref.watch(enabledAddonsProvider.future);
  final client = ref.read(addonHttpClientProvider);
  final sources = addons.where((a) => a.manifest.supports('subtitles', key.type, key.id));
  final results = await Future.wait(sources.map((addon) async {
    try {
      return await client.subtitles(addon, key.type, key.id);
    } on Exception {
      return const <SubtitleSource>[];
    }
  }));
  return results.expand((list) => list).toList(growable: false);
});

