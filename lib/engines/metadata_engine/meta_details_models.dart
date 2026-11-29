import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// An episode (or any playable video) of a title.
class MetaVideo {
  const MetaVideo({
    required this.id,
    required this.title,
    this.season,
    this.episode,
    this.released,
    this.thumbnail,
    this.overview,
  });

  factory MetaVideo.fromJson(JsonMap json) => MetaVideo(
        id: jsonString(json['id']) ?? '',
        title: jsonString(json['title']) ?? jsonString(json['name']) ?? tr('Episódio'),
        season: jsonInt(json['season']),
        episode: jsonInt(json['episode'] ?? json['number']),
        released: jsonDate(json['released'] ?? json['firstAired']),
        thumbnail: jsonString(json['thumbnail']),
        overview: jsonString(json['overview'] ?? json['description']),
      );

  final String id;
  final String title;
  final int? season;
  final int? episode;
  final DateTime? released;
  final String? thumbnail;
  final String? overview;

  String get label {
    if (season != null && episode != null) return tr('T{s} · E{e}', {'s': season, 'e': episode});
    if (episode != null) return 'E$episode';
    return title;
  }
}

/// Full details of a title.
class MetaDetail extends MetaPreview {
  const MetaDetail({
    required super.id,
    required super.type,
    required super.name,
    super.poster,
    super.background,
    super.logo,
    super.description,
    super.releaseInfo,
    super.imdbRating,
    super.genres,
    this.runtime,
    this.cast = const [],
    this.directors = const [],
    this.videos = const [],
  });

  factory MetaDetail.fromJson(JsonMap json, {String? fallbackType}) {
    final p = MetaPreview.fromJson(json, fallbackType: fallbackType);
    final videos = jsonMaps(json['videos'])
        .map(MetaVideo.fromJson)
        .where((v) => v.id.isNotEmpty)
        .toList()
      ..sort((a, b) {
        final s = (a.season ?? 0).compareTo(b.season ?? 0);
        return s != 0 ? s : (a.episode ?? 0).compareTo(b.episode ?? 0);
      });
    return MetaDetail(
      id: p.id,
      type: p.type,
      name: p.name,
      poster: p.poster,
      background: p.background,
      logo: p.logo,
      description: p.description,
      releaseInfo: p.releaseInfo,
      imdbRating: p.imdbRating,
      genres: p.genres,
      runtime: jsonString(json['runtime']),
      cast: jsonStrings(json['cast']),
      directors: jsonStrings(json['director']),
      videos: videos,
    );
  }

  final String? runtime;
  final List<String> cast;
  final List<String> directors;
  final List<MetaVideo> videos;

  /// Season numbers with at least one episode, specials (0) last.
  List<int> get seasons {
    final list = videos.map((v) => v.season).whereType<int>().toSet().toList()..sort();
    if (list.remove(0)) list.add(0);
    return list;
  }

  bool get isSeries => videos.isNotEmpty && type != 'movie';
}

