import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/engines/addons_engine/addon_http_client.dart';
import 'package:vinovim/engines/addons_engine/addon_repository.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_repository.dart';

import 'package:vinovim/engines/addons_engine/stream_models.dart';

/// Streams for a video id, grouped by addon. Addons are queried in parallel.
final streamsProvider =
    FutureProvider.autoDispose.family<List<AddonStreams>, MetaKey>((ref, key) async {
  final addons = await ref.watch(enabledAddonsProvider.future);
  final client = ref.read(addonHttpClientProvider);
  final sources = addons.where((a) => a.manifest.supports('stream', key.type, key.id));
  return Future.wait(sources.map((addon) async {
    try {
      return AddonStreams(addon, await client.streams(addon, key.type, key.id));
    } on Exception catch (e) {
      return AddonStreams(addon, const [], e.toString());
    }
  }));
});

