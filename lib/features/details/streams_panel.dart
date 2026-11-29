import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_models.dart';
import 'package:vinovim/engines/media_engine/player_models.dart';

import 'package:vinovim/engines/addons_engine/stream_models.dart';
import 'package:vinovim/engines/addons_engine/stream_repository.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Lists the sources every stream addon found for a movie or an episode.
class StreamsPanel extends ConsumerWidget {
  const StreamsPanel({super.key, required this.meta, this.video, this.shrinkWrap = false});

  final MetaDetail meta;

  /// The episode, for series. Null for movies.
  final MetaVideo? video;
  final bool shrinkWrap;

  String get _id => video?.id ?? meta.id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (type: meta.type, id: _id);
    final async = ref.watch(streamsProvider(key));
    return async.when(
      loading: () => const Padding(padding: EdgeInsets.all(32), child: LoadingView()),
      error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(streamsProvider(key))),
      data: (groups) {
        if (groups.isEmpty) {
          return MascotMessage(
            image: VvAssets.viniHmm,
            compact: true,
            title: tr('Sem fontes'),
            message: tr('Nenhum addon instalado fornece fontes para este título. Instala um addon de fontes em Addons.'),
          );
        }
        final total = groups.fold<int>(0, (n, g) => n + g.streams.length);
        if (total == 0 && groups.every((g) => g.error == null)) {
          return MascotMessage(
            image: VvAssets.viniSad,
            compact: true,
            title: tr('Nenhuma fonte encontrada'),
            message: tr('Os addons de fontes não encontraram nada para este título.'),
          );
        }
        final children = <Widget>[
          for (final g in groups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(g.addon.manifest.name, style: Theme.of(context).textTheme.titleSmall),
                  ),
                  Text(
                    g.error != null ? tr('Erro') : countLabel(g.streams.length, '{n} fonte', '{n} fontes'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (g.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(describeError(g.error!), style: Theme.of(context).textTheme.bodySmall),
              ),
            for (final s in g.streams) _StreamTile(stream: s, onPlay: () => _play(context, s)),
          ],
        ];
        return shrinkWrap ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children) : ListView(children: children);
      },
    );
  }

  void _play(BuildContext context, StreamSource s) {
    if (!s.isPlayable) {
      showMessage(context, s.unsupportedReason);
      return;
    }
    context.push(
      '/player',
      extra: PlayerArgs(
        url: s.url!,
        headers: s.headers,
        contentId: meta.id,
        contentType: meta.type,
        title: meta.name,
        videoId: video?.id ?? '',
        season: video?.season,
        episode: video?.episode,
        episodeTitle: video?.title,
        poster: meta.poster,
        sourceLabel: [s.addonName, s.name].whereType<String>().join(' · '),
      ),
    );
  }
}

class _StreamTile extends StatelessWidget {
  const _StreamTile({required this.stream, required this.onPlay});

  final StreamSource stream;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final playable = stream.isPlayable;
    final lines = (stream.description ?? '').split('\n').where((l) => l.trim().isNotEmpty).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: VvColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPlay,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: playable ? VvColors.brand : null,
                    color: playable ? null : VvColors.surfaceHigher,
                  ),
                  child: Icon(playable ? Icons.play_arrow_rounded : Icons.block_rounded,
                      color: playable ? VvColors.text : VvColors.textFaint),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stream.name ?? stream.addonName, style: t.titleSmall, maxLines: 2),
                      for (final l in lines.take(3))
                        Text(l, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (!playable)
                        Text(stream.unsupportedReason, style: t.bodySmall?.copyWith(color: VvColors.warning)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
