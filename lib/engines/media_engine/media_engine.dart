import 'dart:async';

import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Position of a playback at one moment.
class PlaybackSnapshot {
  const PlaybackSnapshot({required this.position, required this.duration, required this.completed});

  final Duration position;
  final Duration duration;
  final bool completed;
}

/// Receives playback positions to persist them (history, resume).
typedef ProgressSink = Future<void> Function(PlaybackSnapshot snapshot);

/// A media URL with the HTTP headers the source requires.
class MediaSource {
  const MediaSource(this.url, {this.headers = const {}});

  final String url;
  final Map<String, String> headers;
}

/// Playback engine on top of libmpv (media_kit).
///
/// Owns the native player and its video output, exposes the playback
/// commands and reports progress through [onProgress]. It knows nothing
/// about screens or storage, so the UI and the history module stay apart.
class MediaEngine {
  MediaEngine({
    required bool hardwareDecoding,
    this.onProgress,
    Duration progressInterval = const Duration(seconds: 10),
  }) {
    video = VideoController(
      player,
      configuration: VideoControllerConfiguration(enableHardwareAcceleration: hardwareDecoding),
    );
    _subs
      ..add(player.stream.duration.listen((d) {
        if (d > Duration.zero) _opened = true;
      }))
      ..add(player.stream.completed.listen((done) {
        if (done) unawaited(_report(completed: true));
      }));
    _timer = Timer.periodic(progressInterval, (_) => unawaited(_report()));
  }

  /// Share of the duration after which a title counts as watched.
  static const double watchedThreshold = 0.92;

  final Player player = Player();
  late final VideoController video;
  final ProgressSink? onProgress;

  final _subs = <StreamSubscription<Object?>>[];
  Timer? _timer;
  bool _opened = false;
  bool _disposed = false;

  /// True once the source reported a duration (it started playing).
  bool get isOpened => _opened;

  /// Errors reported by libmpv.
  Stream<String> get errors => player.stream.error;

  Stream<Tracks> get tracks => player.stream.tracks;
  Tracks get currentTracks => player.state.tracks;
  Track get selectedTracks => player.state.track;
  Stream<double> get rateStream => player.stream.rate;
  double get rate => player.state.rate;

  /// Opens [source], optionally starting at [start].
  Future<void> open(MediaSource source, {Duration? start}) => player.open(
        Media(source.url, httpHeaders: source.headers.isEmpty ? null : source.headers, start: start),
      );

  Future<void> playOrPause() => player.playOrPause();
  Future<void> seek(Duration position) => player.seek(position);

  /// Moves the position by [offset], within the media bounds.
  Future<void> seekBy(Duration offset) {
    final duration = player.state.duration;
    var target = player.state.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    return player.seek(target);
  }

  Future<void> setVolume(double volume) => player.setVolume(volume.clamp(0, 100).toDouble());
  Future<void> setRate(double rate) => player.setRate(rate);

  /// Audio tracks a user can pick (without the automatic/none entries).
  static List<AudioTrack> selectableAudio(Tracks tracks) =>
      tracks.audio.where((t) => t.id != 'auto' && t.id != 'no').toList(growable: false);

  /// Subtitle tracks embedded in the media.
  static List<SubtitleTrack> embeddedSubtitles(Tracks tracks) =>
      tracks.subtitle.where((t) => t.id != 'auto' && t.id != 'no' && !t.uri).toList(growable: false);

  Future<void> selectAudio(AudioTrack track) => player.setAudioTrack(track);
  Future<void> selectSubtitle(SubtitleTrack track) => player.setSubtitleTrack(track);
  Future<void> disableSubtitles() => player.setSubtitleTrack(SubtitleTrack.no());

  /// Loads an external subtitle file and turns it on.
  Future<void> selectExternalSubtitle({required String url, required String language, String? title}) =>
      player.setSubtitleTrack(SubtitleTrack.uri(url, title: title ?? language, language: language));

  /// Current position, or null while nothing meaningful has played.
  PlaybackSnapshot? snapshot({bool completed = false}) {
    final position = player.state.position;
    final duration = player.state.duration;
    if (duration <= Duration.zero || position <= Duration.zero) return null;
    final done = completed || position.inMilliseconds >= duration.inMilliseconds * watchedThreshold;
    return PlaybackSnapshot(position: position, duration: duration, completed: done);
  }

  Future<void> _report({bool completed = false}) async {
    final sink = onProgress;
    final snap = snapshot(completed: completed);
    if (sink == null || snap == null || _disposed) return;
    await sink(snap);
  }

  /// Saves the last position, then releases the native player.
  Future<void> dispose() async {
    if (_disposed) return;
    _timer?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    final sink = onProgress;
    final last = snapshot();
    _disposed = true;
    try {
      if (sink != null && last != null) await sink(last);
    } finally {
      await player.dispose();
    }
  }
}

/// Name, in the interface language, of ISO 639 codes commonly used by media
/// and subtitle addons.
String languageName(String code) => switch (code.toLowerCase()) {
      'por' || 'pt' || 'pt-pt' => tr('Português'),
      'pob' || 'pt-br' || 'ptbr' => tr('Português (Brasil)'),
      'eng' || 'en' => tr('Inglês'),
      'spa' || 'es' => tr('Espanhol'),
      'fre' || 'fra' || 'fr' => tr('Francês'),
      'ger' || 'deu' || 'de' => tr('Alemão'),
      'ita' || 'it' => tr('Italiano'),
      'jpn' || 'ja' => tr('Japonês'),
      _ => code,
    };

/// Readable label for an audio or subtitle track.
String trackName(String? title, String? language, String id) {
  final parts = [
    if (language != null && language.isNotEmpty) languageName(language),
    if (title != null && title.isNotEmpty) title,
  ];
  return parts.isEmpty ? tr('Faixa {id}', {'id': id}) : parts.join(' · ');
}
