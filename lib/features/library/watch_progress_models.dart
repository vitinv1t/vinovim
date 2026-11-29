import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Playback progress of one title / episode.
class WatchProgress {
  const WatchProgress({
    required this.contentId,
    required this.type,
    required this.title,
    required this.lastWatchedAt,
    this.videoId = '',
    this.season,
    this.episode,
    this.episodeTitle,
    this.poster,
    this.positionMs = 0,
    this.durationMs = 0,
    this.completed = false,
  });

  factory WatchProgress.fromJson(JsonMap json) => WatchProgress(
        contentId: jsonString(json['content_id']) ?? '',
        type: jsonString(json['content_type']) ?? 'other',
        videoId: jsonString(json['video_id']) ?? '',
        season: jsonInt(json['season']),
        episode: jsonInt(json['episode']),
        title: jsonString(json['title']) ?? tr('Sem título'),
        episodeTitle: jsonString(json['episode_title']),
        poster: jsonString(json['poster_url']),
        positionMs: jsonInt(json['position_ms']) ?? 0,
        durationMs: jsonInt(json['duration_ms']) ?? 0,
        completed: jsonBool(json['completed']),
        lastWatchedAt: jsonDate(json['last_watched_at']) ?? DateTime.now().toUtc(),
      );

  final String contentId;
  final String type;
  final String videoId;
  final int? season;
  final int? episode;
  final String title;
  final String? episodeTitle;
  final String? poster;
  final int positionMs;
  final int durationMs;
  final bool completed;
  final DateTime lastWatchedAt;

  double get progress => durationMs <= 0 ? 0 : (positionMs / durationMs).clamp(0, 1).toDouble();

  /// Worth resuming: started, not finished.
  bool get resumable => !completed && positionMs > 15000;

  String get subtitle {
    if (season != null && episode != null) {
      final label = tr('T{s} · E{e}', {'s': season, 'e': episode});
      return episodeTitle == null ? label : '$label · $episodeTitle';
    }
    return episodeTitle ?? '';
  }

  MetaPreview toMeta() => MetaPreview(id: contentId, type: type, name: title, poster: poster);

  JsonMap toJson() => {
        'content_id': contentId,
        'content_type': type,
        'video_id': videoId,
        'season': season,
        'episode': episode,
        'title': title,
        'episode_title': episodeTitle,
        'poster_url': poster,
        'position_ms': positionMs,
        'duration_ms': durationMs,
        'completed': completed,
        'last_watched_at': lastWatchedAt.toIso8601String(),
      };
}

