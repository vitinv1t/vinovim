import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vinovim/engines/sync_engine/local_store.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Device playback preferences.
class AppSettings {
  const AppSettings({
    this.resumePlayback = true,
    this.hardwareDecoding = true,
    this.subtitleLanguage = '',
  });

  /// Continue where playback stopped.
  final bool resumePlayback;

  /// GPU video output (turn off if video shows artefacts).
  final bool hardwareDecoding;

  /// ISO 639 prefix of the subtitle turned on automatically ('' = off).
  final String subtitleLanguage;

  AppSettings copyWith({bool? resumePlayback, bool? hardwareDecoding, String? subtitleLanguage}) => AppSettings(
        resumePlayback: resumePlayback ?? this.resumePlayback,
        hardwareDecoding: hardwareDecoding ?? this.hardwareDecoding,
        subtitleLanguage: subtitleLanguage ?? this.subtitleLanguage,
      );
}

/// Languages offered for automatic subtitles (code prefix → label).
Map<String, String> get subtitleLanguages => {
      '': tr('Desligadas'),
      'por': tr('Português'),
      'pob': tr('Português (Brasil)'),
      'eng': tr('Inglês'),
      'spa': tr('Espanhol'),
      'fre': tr('Francês'),
    };

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  LocalStore get _store => ref.read(localStoreProvider);

  @override
  AppSettings build() {
    final store = ref.watch(localStoreProvider);
    return AppSettings(
      resumePlayback: store.getBool('settings.resume') ?? true,
      hardwareDecoding: store.getBool('settings.hwdec') ?? true,
      subtitleLanguage: store.getString('settings.subtitles') ?? '',
    );
  }

  Future<void> setResume(bool value) async {
    state = state.copyWith(resumePlayback: value);
    await _store.setBool('settings.resume', value);
  }

  Future<void> setHardwareDecoding(bool value) async {
    state = state.copyWith(hardwareDecoding: value);
    await _store.setBool('settings.hwdec', value);
  }

  Future<void> setSubtitleLanguage(String code) async {
    state = state.copyWith(subtitleLanguage: code);
    await _store.setString('settings.subtitles', code);
  }
}
