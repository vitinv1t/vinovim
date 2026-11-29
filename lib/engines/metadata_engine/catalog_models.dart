import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/addons_engine/addon_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// A title as listed in catalogs and search results.
class MetaPreview {
  const MetaPreview({
    required this.id,
    required this.type,
    required this.name,
    this.poster,
    this.background,
    this.logo,
    this.description,
    this.releaseInfo,
    this.imdbRating,
    this.genres = const [],
  });

  factory MetaPreview.fromJson(JsonMap json, {String? fallbackType}) => MetaPreview(
        id: jsonString(json['id']) ?? jsonString(json['imdb_id']) ?? '',
        type: jsonString(json['type']) ?? fallbackType ?? 'other',
        name: jsonString(json['name']) ?? jsonString(json['title']) ?? tr('Sem título'),
        poster: jsonString(json['poster']),
        background: jsonString(json['background']),
        logo: jsonString(json['logo']),
        description: jsonString(json['description']),
        releaseInfo: jsonString(json['releaseInfo']) ?? jsonString(json['year']),
        imdbRating: jsonString(json['imdbRating']),
        genres: jsonStrings(json['genres'] ?? json['genre']),
      );

  final String id;
  final String type;
  final String name;
  final String? poster;
  final String? background;
  final String? logo;
  final String? description;
  final String? releaseInfo;
  final String? imdbRating;
  final List<String> genres;
}

/// A catalog together with the addon that serves it.
class CatalogRef {
  const CatalogRef(this.addon, this.catalog);

  final InstalledAddon addon;
  final ManifestCatalog catalog;

  /// Stable key used by providers and widgets.
  String get key => '${addon.transportUrl}|${catalog.type}|${catalog.id}';

  String get title => catalog.name;
}

/// Arguments of a catalog page request.
typedef CatalogQuery = ({String key, int skip, String? genre});

