import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:vinovim/core/config/env.dart';
import 'package:vinovim/core/i18n/i18n.dart';
import 'package:vinovim/engines/sync_engine/backend.dart';

/// Title texts in the interface language.
class LocalizedText {
  const LocalizedText({this.title, this.overview});

  final String? title;
  final String? overview;
}

/// Translated synopses and episode titles from The Movie Database (TMDB),
/// looked up by IMDb id. Disabled when the build has no `TMDB_API_KEY`.
class TmdbClient {
  TmdbClient(this._http, this._key);

  final http.Client _http;
  final String _key;

  bool get enabled => _key.isNotEmpty;

  static final RegExp _imdbId = RegExp(r'^tt\d+$');

  /// Accepts both the v3 API key and the v4 read access token.
  bool get _bearer => _key.length > 60;

  Future<Map<String, Object?>?> _get(String path, Map<String, String> query) async {
    final uri = Uri.https('api.themoviedb.org', path, {...query, if (!_bearer) 'api_key': _key});
    final res = await _http.get(uri, headers: {
      'Accept': 'application/json',
      if (_bearer) 'Authorization': 'Bearer $_key',
    }).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    return body is Map<String, Object?> ? body : null;
  }

  /// TMDB result for an IMDb id: (`movie` or `tv`, TMDB id, raw entry).
  Future<({String kind, int id, Map<String, Object?> entry})?> _find(String imdbId, String language) async {
    final body = await _get('/3/find/$imdbId', {'external_source': 'imdb_id', 'language': language});
    if (body == null) return null;
    for (final (field, kind) in const [('movie_results', 'movie'), ('tv_results', 'tv')]) {
      final list = body[field];
      if (list is List && list.isNotEmpty && list.first is Map<String, Object?>) {
        final entry = list.first as Map<String, Object?>;
        final id = entry['id'];
        if (id is int) return (kind: kind, id: id, entry: entry);
      }
    }
    return null;
  }

  static String? _text(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;

  /// Synopsis and title of a movie or series in [language].
  Future<LocalizedText?> title(String imdbId, String language) async {
    if (!enabled || !_imdbId.hasMatch(imdbId)) return null;
    final found = await _find(imdbId, language);
    if (found == null) return null;
    final e = found.entry;
    return LocalizedText(title: _text(e['title'] ?? e['name']), overview: _text(e['overview']));
  }

  /// Episode texts of one season, by episode number.
  Future<Map<int, LocalizedText>> season(String imdbId, int season, String language) async {
    if (!enabled || !_imdbId.hasMatch(imdbId)) return const {};
    final found = await _find(imdbId, language);
    if (found == null || found.kind != 'tv') return const {};
    final body = await _get('/3/tv/${found.id}/season/$season', {'language': language});
    final episodes = body?['episodes'];
    if (episodes is! List) return const {};
    return {
      for (final e in episodes.whereType<Map<String, Object?>>())
        if (e['episode_number'] is int)
          e['episode_number']! as int: LocalizedText(title: _text(e['name']), overview: _text(e['overview'])),
    };
  }
}

final tmdbClientProvider = Provider<TmdbClient>((ref) => TmdbClient(ref.watch(httpClientProvider), Env.tmdbApiKey));

/// Synopsis of a title in the interface language, or null when there is no
/// translation (the addon text is used only in English).
final localizedTitleProvider = FutureProvider.family<LocalizedText?, String>((ref, imdbId) async {
  final language = ref.watch(languageProvider);
  if (language == AppLanguage.en) return null;
  final client = ref.watch(tmdbClientProvider);
  try {
    for (final code in language.metadataLanguages) {
      final text = await client.title(imdbId, code);
      if (text?.overview != null) return text;
    }
  } on Exception {
    return null;
  }
  return null;
});

/// Episode titles and synopses of a season in the interface language.
final localizedSeasonProvider =
    FutureProvider.family<Map<int, LocalizedText>, ({String imdbId, int season})>((ref, key) async {
  final language = ref.watch(languageProvider);
  if (language == AppLanguage.en) return const {};
  final client = ref.watch(tmdbClientProvider);
  try {
    for (final code in language.metadataLanguages) {
      final map = await client.season(key.imdbId, key.season, code);
      if (map.values.any((e) => e.overview != null)) return map;
    }
  } on Exception {
    return const {};
  }
  return const {};
});

/// Text of the addon shown only when it matches the interface language.
bool get addonTextMatchesLanguage => I18n.language == AppLanguage.en;
