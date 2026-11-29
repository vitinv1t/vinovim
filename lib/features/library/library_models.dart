import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// A title saved to "A minha lista".
class LibraryItem {
  const LibraryItem({
    required this.contentId,
    required this.type,
    required this.title,
    required this.addedAt,
    this.poster,
    this.background,
    this.releaseInfo,
  });

  factory LibraryItem.fromMeta(MetaPreview meta) => LibraryItem(
        contentId: meta.id,
        type: meta.type,
        title: meta.name,
        poster: meta.poster,
        background: meta.background,
        releaseInfo: meta.releaseInfo,
        addedAt: DateTime.now().toUtc(),
      );

  factory LibraryItem.fromJson(JsonMap json) => LibraryItem(
        contentId: jsonString(json['content_id']) ?? '',
        type: jsonString(json['content_type']) ?? 'other',
        title: jsonString(json['title']) ?? tr('Sem título'),
        poster: jsonString(json['poster_url']),
        background: jsonString(json['background_url']),
        releaseInfo: jsonString(json['release_info']),
        addedAt: jsonDate(json['added_at']) ?? DateTime.now().toUtc(),
      );

  final String contentId;
  final String type;
  final String title;
  final String? poster;
  final String? background;
  final String? releaseInfo;
  final DateTime addedAt;

  MetaPreview toMeta() => MetaPreview(
        id: contentId,
        type: type,
        name: title,
        poster: poster,
        background: background,
        releaseInfo: releaseInfo,
      );

  JsonMap toJson() => {
        'content_id': contentId,
        'content_type': type,
        'title': title,
        'poster_url': poster,
        'background_url': background,
        'release_info': releaseInfo,
        'added_at': addedAt.toIso8601String(),
      };
}

