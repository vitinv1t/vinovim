import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/settings/settings_repository.dart';
import 'package:vinovim/features/watchprogress/watch_progress_models.dart';
import 'package:vinovim/features/watchprogress/watch_progress_repository.dart';

import 'addon_subtitle_loader.dart';
import 'player_models.dart';

/// Full-screen player (libmpv through media_kit) with resume, external
/// subtitles from addons, audio/subtitle track menus and progress saving.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.args});

  final PlayerArgs args;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final Player _player = Player();
  late final VideoController _video;
  final _subs = <StreamSubscription<Object?>>[];
  Timer? _saveTimer;
  final _external = ValueNotifier<List<SubtitleSource>>(const []);
  late final ProviderSubscription<AsyncValue<List<SubtitleSource>>> _subtitleSub;
  late final WatchProgressController _progress;
  bool _subtitlePicked = false;
  String? _error;
  bool _opened = false;

  PlayerArgs get _a => widget.args;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _progress = ref.read(watchProgressProvider.notifier);
    _video = VideoController(
      _player,
      configuration: VideoControllerConfiguration(enableHardwareAcceleration: settings.hardwareDecoding),
    );
    _subs.add(_player.stream.error.listen((e) {
      if (mounted && !_opened) setState(() => _error = e);
    }));
    _subs.add(_player.stream.duration.listen((d) {
      if (d > Duration.zero) _opened = true;
    }));
    _subs.add(_player.stream.completed.listen((done) {
      if (done) unawaited(_save(completed: true));
    }));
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
    _saveTimer = Timer.periodic(const Duration(seconds: 10), (_) => unawaited(_save()));
  }

  Future<void> _open() async {
    final settings = ref.read(settingsProvider);
    Duration? start;
    if (settings.resumePlayback) {
      final saved = ref.read(progressProvider((contentId: _a.contentId, videoId: _a.videoId)));
      if (saved != null && saved.resumable) start = Duration(milliseconds: saved.positionMs);
    }
    await _player.open(Media(_a.url, httpHeaders: _a.headers.isEmpty ? null : _a.headers, start: start));
  }

  /// Turns on the first addon subtitle in the preferred language, if set.
  Future<void> _autoSelectSubtitle(List<SubtitleSource> list) async {
    final lang = ref.read(settingsProvider).subtitleLanguage;
    if (lang.isEmpty) return;
    final match = list.where((s) => s.lang.toLowerCase().startsWith(lang));
    if (match.isEmpty) return;
    final s = match.first;
    await _player.setSubtitleTrack(SubtitleTrack.uri(s.url, title: languageName(s.lang), language: s.lang));
  }

  Future<void> _save({bool completed = false}) async {
    final position = _player.state.position;
    final duration = _player.state.duration;
    if (duration <= Duration.zero || position <= Duration.zero) return;
    final done = completed || position.inMilliseconds >= duration.inMilliseconds * 0.92;
    await _progress.record(WatchProgress(
          contentId: _a.contentId,
          type: _a.contentType,
          videoId: _a.videoId,
          season: _a.season,
          episode: _a.episode,
          title: _a.title,
          episodeTitle: _a.episodeTitle,
          poster: _a.poster,
          positionMs: position.inMilliseconds,
          durationMs: duration.inMilliseconds,
          completed: done,
          lastWatchedAt: DateTime.now().toUtc(),
        ));
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _subtitleSub.close();
    _external.dispose();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    // Save before the player is released (fire-and-forget: the notifier
    // outlives this screen).
    final saving = _save();
    unawaited(saving.whenComplete(_player.dispose));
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
          tooltip: 'Voltar',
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
        _AudioMenu(player: _player),
        ValueListenableBuilder<List<SubtitleSource>>(
          valueListenable: _external,
          builder: (_, list, _) => _SubtitleMenu(player: _player, external: list),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final top = _topBar();
    const seek = VvColors.pink;
    final video = Video(
      controller: _video,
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
                title: 'Não foi possível reproduzir',
                message: '$_error\n\nExperimenta outra fonte.',
                action: FilledButton(onPressed: _close, child: const Text('Voltar')),
              ),
            ),
        ],
      ),
    );
  }
}

class _AudioMenu extends StatelessWidget {
  const _AudioMenu({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) => StreamBuilder<Tracks>(
        stream: player.stream.tracks,
        initialData: player.state.tracks,
        builder: (context, snap) {
          final tracks = (snap.data?.audio ?? const <AudioTrack>[])
              .where((t) => t.id != 'auto' && t.id != 'no')
              .toList();
          if (tracks.length < 2) return const SizedBox.shrink();
          return PopupMenuButton<AudioTrack>(
            tooltip: 'Áudio',
            icon: const Icon(Icons.graphic_eq_rounded, color: Colors.white),
            onSelected: player.setAudioTrack,
            itemBuilder: (_) => [
              for (final t in tracks)
                CheckedPopupMenuItem(
                  value: t,
                  checked: player.state.track.audio == t,
                  child: Text(_trackName(t.title, t.language, t.id)),
                ),
            ],
          );
        },
      );
}

class _SubtitleMenu extends StatelessWidget {
  const _SubtitleMenu({required this.player, required this.external});

  final Player player;
  final List<SubtitleSource> external;

  @override
  Widget build(BuildContext context) => StreamBuilder<Tracks>(
        stream: player.stream.tracks,
        initialData: player.state.tracks,
        builder: (context, snap) {
          final embedded = (snap.data?.subtitle ?? const <SubtitleTrack>[])
              .where((t) => t.id != 'auto' && t.id != 'no' && !t.uri)
              .toList();
          final current = player.state.track.subtitle;
          return PopupMenuButton<SubtitleTrack>(
            tooltip: 'Legendas',
            icon: const Icon(Icons.closed_caption_rounded, color: Colors.white),
            onSelected: player.setSubtitleTrack,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: SubtitleTrack.no(),
                checked: current.id == 'no',
                child: const Text('Desligadas'),
              ),
              if (embedded.isNotEmpty) const PopupMenuDivider(),
              for (final t in embedded)
                CheckedPopupMenuItem(
                  value: t,
                  checked: current == t,
                  child: Text(_trackName(t.title, t.language, t.id)),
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

String _trackName(String? title, String? language, String id) {
  final parts = [
    if (language != null && language.isNotEmpty) languageName(language),
    if (title != null && title.isNotEmpty) title,
  ];
  return parts.isEmpty ? 'Faixa $id' : parts.join(' · ');
}

/// Portuguese name for ISO 639 codes commonly used by subtitle addons.
String languageName(String code) => switch (code.toLowerCase()) {
      'por' || 'pt' || 'pt-pt' => 'Português',
      'pob' || 'pt-br' || 'ptbr' => 'Português (Brasil)',
      'eng' || 'en' => 'Inglês',
      'spa' || 'es' => 'Espanhol',
      'fre' || 'fra' || 'fr' => 'Francês',
      'ger' || 'deu' || 'de' => 'Alemão',
      'ita' || 'it' => 'Italiano',
      'jpn' || 'ja' => 'Japonês',
      _ => code,
    };
