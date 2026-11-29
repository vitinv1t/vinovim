import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/engines/addons_engine/addon_http_client.dart';
import 'package:vinovim/engines/addons_engine/addon_repository.dart';

import 'package:vinovim/engines/metadata_engine/catalog_models.dart';

/// Every browsable catalog of the enabled addons, in addon order.
final browsableCatalogsProvider = FutureProvider<List<CatalogRef>>((ref) async {
  final addons = await ref.watch(enabledAddonsProvider.future);
  return [
    for (final addon in addons)
      for (final catalog in addon.manifest.catalogs)
        if (catalog.isBrowsable && !catalog.requiresGenre) CatalogRef(addon, catalog),
  ];
});

/// Catalogs that accept a free-text search.
final searchableCatalogsProvider = FutureProvider<List<CatalogRef>>((ref) async {
  final addons = await ref.watch(enabledAddonsProvider.future);
  return [
    for (final addon in addons)
      for (final catalog in addon.manifest.catalogs)
        if (catalog.supportsSearch) CatalogRef(addon, catalog),
  ];
});

/// One page of a catalog.
final catalogPageProvider =
    FutureProvider.autoDispose.family<List<MetaPreview>, CatalogQuery>((ref, query) async {
  final catalogs = await ref.watch(browsableCatalogsProvider.future);
  final match = catalogs.where((c) => c.key == query.key);
  if (match.isEmpty) return const [];
  final c = match.first;
  return ref.read(addonHttpClientProvider).catalog(c.addon, c.catalog, skip: query.skip, genre: query.genre);
});

