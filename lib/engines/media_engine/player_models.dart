import 'package:vinovim/core/i18n/i18n.dart';

/// Everything the player needs to play one source and save progress.
class PlayerArgs {
  const PlayerArgs({
    required this.url,
    required this.contentId,
    required this.contentType,
    required this.title,
    this.headers = const {},
    this.videoId = '',
    this.season,
    this.episode,
    this.episodeTitle,
    this.poster,
    this.sourceLabel,
  });

  final String url;
  final Map<String, String> headers;
  final String contentId;
  final String contentType;
  final String title;

  /// Episode/video id ('' for movies).
  final String videoId;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final String? poster;

  /// Shown under the title (addon + stream name).
  final String? sourceLabel;

  /// Id used to look up subtitles: the episode id for series.
  String get subtitlesId => videoId.isEmpty ? contentId : videoId;

  String get heading {
    if (season != null && episode != null) {
      return '$title · ${tr('T{s} · E{e}', {'s': season, 'e': episode})}';
    }
    return title;
  }
}
