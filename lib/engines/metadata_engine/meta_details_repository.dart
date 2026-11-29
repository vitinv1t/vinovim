import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/engines/addons_engine/addon_http_client.dart';
import 'package:vinovim/engines/addons_engine/addon_repository.dart';

import 'package:vinovim/engines/metadata_engine/meta_details_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Identifies a title or one of its videos.
typedef MetaKey = ({String type, String id});

/// Full details from the first addon able to describe the title.
final metaDetailProvider = FutureProvider.autoDispose.family<MetaDetail, MetaKey>((ref, key) async {
  final addons = await ref.watch(enabledAddonsProvider.future);
  final client = ref.read(addonHttpClientProvider);
  Object? lastError;
  for (final addon in addons.where((a) => a.manifest.supports('meta', key.type, key.id))) {
    try {
      final meta = await client.meta(addon, key.type, key.id);
      if (meta != null) return meta;
    } on Exception catch (e) {
      lastError = e;
    }
  }
  if (lastError != null) throw lastError;
  throw AddonException(tr('Nenhum addon instalado tem detalhes para este título.'));
});

