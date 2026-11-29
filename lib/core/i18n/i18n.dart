import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/core/i18n/strings_en.dart';
import 'package:vinovim/core/i18n/strings_pt_br.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';

/// Languages of the interface. Portuguese (Portugal) is the default and the
/// source language: its texts are the translation keys.
enum AppLanguage {
  ptPT('pt-PT', 'Português (Portugal)', Locale('pt', 'PT')),
  ptBR('pt-BR', 'Português (Brasil)', Locale('pt', 'BR')),
  en('en', 'English', Locale('en'));

  const AppLanguage(this.code, this.nativeName, this.locale);

  final String code;

  /// Name of the language written in that language.
  final String nativeName;
  final Locale locale;

  static AppLanguage fromCode(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => AppLanguage.ptPT);

  /// Metadata languages to try, best first.
  List<String> get metadataLanguages => switch (this) {
        AppLanguage.ptPT => const ['pt-PT', 'pt-BR'],
        AppLanguage.ptBR => const ['pt-BR', 'pt-PT'],
        AppLanguage.en => const ['en-US'],
      };
}

/// Current interface language, read by [tr].
abstract final class I18n {
  static AppLanguage language = AppLanguage.ptPT;
}

Map<String, String>? _tableOf(AppLanguage language) => switch (language) {
      AppLanguage.ptPT => null,
      AppLanguage.ptBR => ptBrStrings,
      AppLanguage.en => enStrings,
    };

/// Translates a Portuguese (Portugal) text to the current language.
/// `{name}` placeholders are replaced with [args].
String tr(String key, [Map<String, Object?> args = const {}]) {
  var text = _tableOf(I18n.language)?[key] ?? key;
  for (final e in args.entries) {
    text = text.replaceAll('{${e.key}}', '${e.value}');
  }
  return text;
}

/// Count with singular/plural: [one] and [other] are translation keys with a
/// `{n}` placeholder, e.g. `'{n} título'` / `'{n} títulos'`.
String countLabel(int count, String one, String other) => tr(count == 1 ? one : other, {'n': count});

/// Translation table of a language (null for the source language).
Map<String, String>? translationsOf(AppLanguage language) => _tableOf(language);

final languageProvider = NotifierProvider<LanguageController, AppLanguage>(LanguageController.new);

class LanguageController extends Notifier<AppLanguage> {
  static const String _key = 'settings.language';

  @override
  AppLanguage build() {
    final language = AppLanguage.fromCode(ref.watch(localStoreProvider).getString(_key));
    I18n.language = language;
    return language;
  }

  Future<void> select(AppLanguage language) async {
    I18n.language = language;
    state = language;
    await ref.read(localStoreProvider).setString(_key, language.code);
  }
}

/// Genre names as sent by catalog addons (English) in the current language.
String genreName(String genre) {
  if (I18n.language == AppLanguage.en) return genre;
  final key = genre.trim().toLowerCase();
  final pt = _genres[key];
  if (pt == null) return genre;
  if (I18n.language == AppLanguage.ptBR) return _genresBr[key] ?? pt;
  return pt;
}

const Map<String, String> _genres = {
  'action': 'Ação',
  'adventure': 'Aventura',
  'action & adventure': 'Ação e aventura',
  'animation': 'Animação',
  'anime': 'Anime',
  'biography': 'Biografia',
  'comedy': 'Comédia',
  'crime': 'Crime',
  'documentary': 'Documentário',
  'drama': 'Drama',
  'family': 'Família',
  'fantasy': 'Fantasia',
  'film-noir': 'Film noir',
  'game-show': 'Concurso',
  'history': 'História',
  'horror': 'Terror',
  'kids': 'Infantil',
  'music': 'Música',
  'musical': 'Musical',
  'mystery': 'Mistério',
  'news': 'Notícias',
  'reality': 'Reality show',
  'reality-tv': 'Reality show',
  'romance': 'Romance',
  'sci-fi': 'Ficção científica',
  'science fiction': 'Ficção científica',
  'sci-fi & fantasy': 'Ficção científica e fantasia',
  'short': 'Curta-metragem',
  'soap': 'Novela',
  'sport': 'Desporto',
  'talk': 'Talk show',
  'talk-show': 'Talk show',
  'thriller': 'Thriller',
  'tv movie': 'Telefilme',
  'war': 'Guerra',
  'war & politics': 'Guerra e política',
  'western': 'Western',
};

const Map<String, String> _genresBr = {
  'sport': 'Esporte',
  'thriller': 'Suspense',
  'western': 'Faroeste',
  'game-show': 'Game show',
  'tv movie': 'Filme para TV',
};
