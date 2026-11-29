import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show AudioTrack, SubtitleTrack, Tracks;
import 'package:media_kit_video/media_kit_video.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/settings/settings_repository.dart';
import 'package:vinovim/features/library/watch_progress_models.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';

import 'package:vinovim/engines/media_engine/addon_subtitle_loader.dart';
import 'package:vinovim/engines/media_engine/media_engine.dart';
import 'package:vinovim/engines/media_engine/player_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Full-screen player: controls and menus on top of the [MediaEngine].
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.args});

  final PlayerArgs args;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final MediaEngine _engine;
  final _external = ValueNotifier<List<SubtitleSource>>(const []);
  late final ProviderSubscription<AsyncValue<List<SubtitleSource>>> _subtitleSub;
  late final WatchProgressController _progress;
  StreamSubscription<String>? _errorSub;
  bool _subtitlePicked = false;
  String? _error;

  PlayerArgs get _a => widget.args;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _progress = ref.read(watchProgressProvider.notifier);
    _engine = MediaEngine(hardwareDecoding: settings.hardwareDecoding, onProgress: _save);
    _errorSub = _engine.errors.listen((e) {
      if (mounted && !_engine.isOpened) setState(() => _error = e);
    });
    unawaited(_open());
    _subtitleSub = ref.listenManual(
      subtitlesProvider((type: _a.contentType, id: _a.subtitlesId)),
      (_, next) {
        final list = next.value;
        if (list == null) return;
        _external.value = list;
        if (!_subtitlePicked) {
          _subtitlePicked = true;
          unawaited(_autoSelectSubtitle(list));
        }
      },
      fireImmediately: true,
    );
  }

  Future<void> _open() async {
    final settings = ref.read(settingsProvider);
    Duration? start;
    if (settings.resumePlayback) {
      final saved = ref.read(progressProvider((contentId: _a.contentId, videoId: _a.videoId)));
      if (saved != null && saved.resumable) start = Duration(milliseconds: saved.positionMs);
    }
    await _engine.open(MediaSource(_a.url, headers: _a.headers), start: start);
  }

  /// Turns on the first addon subtitle in the preferred language, if set.
  Future<void> _autoSelectSubtitle(List<SubtitleSource> list) async {
    final lang = ref.read(settingsProvider).subtitleLanguage;
    if (lang.isEmpty) return;
    final match = list.where((s) => s.lang.toLowerCase().startsWith(lang));
    if (match.isEmpty) return;
    final s = match.first;
    await _engine.selectExternalSubtitle(url: s.url, language: s.lang, title: languageName(s.lang));
  }

  /// Persists a playback position through the history module.
  Future<void> _save(PlaybackSnapshot snap) => _progress.record(WatchProgress(
        contentId: _a.contentId,
        type: _a.contentType,
        videoId: _a.videoId,
        season: _a.season,
        episode: _a.episode,
        title: _a.title,
        episodeTitle: _a.episodeTitle,
        poster: _a.poster,
        positionMs: snap.position.inMilliseconds,
        durationMs: snap.duration.inMilliseconds,
        completed: snap.completed,
        lastWatchedAt: DateTime.now().toUtc(),
      ));

  @override
  void dispose() {
    _subtitleSub.close();
    _external.dispose();
    unawaited(_errorSub?.cancel());
    // The engine saves the last position and then releases libmpv; the
    // history notifier outlives this screen, so this may finish later.
    unawaited(_engine.dispose());
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  List<Widget> _topBar() => [
        IconButton(
          tooltip: tr('Voltar'),
          onPressed: _close,
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_a.heading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
              if (_a.sourceLabel != null && _a.sourceLabel!.isNotEmpty)
                Text(_a.sourceLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
        _SpeedMenu(engine: _engine),
        _AudioMenu(engine: _engine),
        ValueListenableBuilder<List<SubtitleSource>>(
          valueListenable: _external,
          builder: (_, list, _) => _SubtitleMenu(engine: _engine, external: list),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final top = _topBar();
    const seek = VvColors.pink;
    final video = Video(
      controller: _engine.video,
      subtitleViewConfiguration: const SubtitleViewConfiguration(
        style: TextStyle(
          fontSize: 44,
          color: Colors.white,
          fontWeight: FontWeight.w600,
          shadows: [Shadow(blurRadius: 6, color: Colors.black)],
        ),
      ),
    );
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MaterialVideoControlsTheme(
            normal: MaterialVideoControlsThemeData(
              topButtonBar: top,
              seekBarPositionColor: seek,
              seekBarThumbColor: seek,
            ),
            fullscreen: MaterialVideoControlsThemeData(
              topButtonBar: top,
              seekBarPositionColor: seek,
              seekBarThumbColor: seek,
            ),
            child: MaterialDesktopVideoControlsTheme(
              normal: MaterialDesktopVideoControlsThemeData(
                topButtonBar: top,
                seekBarPositionColor: seek,
                seekBarThumbColor: seek,
              ),
              fullscreen: MaterialDesktopVideoControlsThemeData(
                topButtonBar: top,
                seekBarPositionColor: seek,
                seekBarThumbColor: seek,
              ),
              child: video,
            ),
          ),
          if (_error != null)
            ColoredBox(
              color: Colors.black,
              child: MascotMessage(
                image: VvAssets.viniSad,
                title: tr('Não foi possível reproduzir'),
                message: '$_error\n\n${tr('Experimenta outra fonte.')}',
                action: FilledButton(onPressed: _close, child: Text(tr('Voltar'))),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpeedMenu extends StatelessWidget {
  const _SpeedMenu({required this.engine});

  final MediaEngine engine;

  static const List<double> speeds = [0.5, 0.75, 1, 1.25, 1.5, 2];

  @override
  Widget build(BuildContext context) => StreamBuilder<double>(
        stream: engine.rateStream,
        initialData: engine.rate,
        builder: (context, snap) {
          final current = snap.data ?? 1;
          return PopupMenuButton<double>(
            tooltip: tr('Velocidade'),
            icon: const Icon(Icons.speed_rounded, color: Colors.white),
            onSelected: engine.setRate,
            itemBuilder: (_) => [
              for (final s in speeds)
                CheckedPopupMenuItem(
                  value: s,
                  checked: (current - s).abs() < 0.01,
                  child: Text(s == 1 ? tr('Normal') : '${s.toString().replaceAll('.', ',')}×'),
                ),
            ],
          );
        },
      );
}

class _AudioMenu extends StatelessWidget {
  const _AudioMenu({required this.engine});

  final MediaEngine engine;

  @override
  Widget build(BuildContext context) => StreamBuilder<Tracks>(
        stream: engine.tracks,
        initialData: engine.currentTracks,
        builder: (context, snap) {
          final data = snap.data;
          final tracks = data == null ? const <AudioTrack>[] : MediaEngine.selectableAudio(data);
          if (tracks.length < 2) return const SizedBox.shrink();
          return PopupMenuButton<AudioTrack>(
            tooltip: tr('Áudio'),
            icon: const Icon(Icons.graphic_eq_rounded, color: Colors.white),
            onSelected: engine.selectAudio,
            itemBuilder: (_) => [
              for (final t in tracks)
                CheckedPopupMenuItem(
                  value: t,
                  checked: engine.selectedTracks.audio == t,
                  child: Text(trackName(t.title, t.language, t.id)),
                ),
            ],
          );
        },
      );
}

class _SubtitleMenu extends StatelessWidget {
  const _SubtitleMenu({required this.engine, required this.external});

  final MediaEngine engine;
  final List<SubtitleSource> external;

  @override
  Widget build(BuildContext context) => StreamBuilder<Tracks>(
        stream: engine.tracks,
        initialData: engine.currentTracks,
        builder: (context, snap) {
          final data = snap.data;
          final embedded = data == null ? const <SubtitleTrack>[] : MediaEngine.embeddedSubtitles(data);
          final current = engine.selectedTracks.subtitle;
          return PopupMenuButton<SubtitleTrack>(
            tooltip: tr('Legendas'),
            icon: const Icon(Icons.closed_caption_rounded, color: Colors.white),
            onSelected: engine.selectSubtitle,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: SubtitleTrack.no(),
                checked: current.id == 'no',
                child: Text(tr('Desligadas')),
              ),
              if (embedded.isNotEmpty) const PopupMenuDivider(),
              for (final t in embedded)
                CheckedPopupMenuItem(
                  value: t,
                  checked: current == t,
                  child: Text(trackName(t.title, t.language, t.id)),
                ),
              if (external.isNotEmpty) const PopupMenuDivider(),
              for (final s in external.take(40))
                CheckedPopupMenuItem(
                  value: SubtitleTrack.uri(s.url, title: languageName(s.lang), language: s.lang),
                  checked: current.id == s.url,
                  child: Text('${languageName(s.lang)} · addon'),
                ),
            ],
          );
        },
      );
}
