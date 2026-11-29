import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/engines/addons_engine/addon_http_client.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';

/// Results of one catalog for a search.
class SearchGroup {
  const SearchGroup(this.catalog, this.results, [this.error]);

  final CatalogRef catalog;
  final List<MetaPreview> results;
  final String? error;
}

final searchProvider =
    FutureProvider.autoDispose.family<List<SearchGroup>, String>((ref, text) async {
  final query = text.trim();
  if (query.length < 2) return const [];
  final catalogs = await ref.watch(searchableCatalogsProvider.future);
  final client = ref.read(addonHttpClientProvider);
  final groups = await Future.wait(catalogs.map((c) async {
    try {
      return SearchGroup(c, await client.catalog(c.addon, c.catalog, search: query));
    } on Exception catch (e) {
      return SearchGroup(c, const [], e.toString());
    }
  }));
  return groups.where((g) => g.results.isNotEmpty || g.error != null).toList(growable: false);
});
