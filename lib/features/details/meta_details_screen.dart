import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/features/library/library_repository.dart';
import 'package:vinovim/features/details/streams_panel.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';

import 'package:vinovim/engines/metadata_engine/meta_details_models.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_repository.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Details of a title: artwork, information, episodes and sources.
class MetaDetailsScreen extends ConsumerWidget {
  const MetaDetailsScreen({super.key, required this.type, required this.id, this.preview});

  final String type;
  final String id;
  final MetaPreview? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (type: type, id: id);
    final async = ref.watch(metaDetailProvider(key));
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.all(6),
          child: IconButton.filledTonal(
            tooltip: tr('Voltar'),
            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
      ),
      body: async.when(
        loading: () => preview == null ? const LoadingView() : _DetailsBody(meta: _fromPreview(preview!), loading: true),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(metaDetailProvider(key))),
        data: (meta) => _DetailsBody(meta: meta),
      ),
    );
  }

  static MetaDetail _fromPreview(MetaPreview p) => MetaDetail(
        id: p.id,
        type: p.type,
        name: p.name,
        poster: p.poster,
        background: p.background,
        logo: p.logo,
        description: p.description,
        releaseInfo: p.releaseInfo,
        imdbRating: p.imdbRating,
        genres: p.genres,
      );
}

class _DetailsBody extends ConsumerStatefulWidget {
  const _DetailsBody({required this.meta, this.loading = false});

  final MetaDetail meta;
  final bool loading;

  @override
  ConsumerState<_DetailsBody> createState() => _DetailsBodyState();
}

class _DetailsBodyState extends ConsumerState<_DetailsBody> {
  int? _season;
  MetaVideo? _episode;

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta;
    final wide = VvLayout.isWide(context);
    final pad = VvLayout.hPad(context);
    final t = Theme.of(context).textTheme;
    final seasons = meta.seasons;
    final season = _season ?? (seasons.isEmpty ? null : seasons.first);
    final episodes = meta.videos.where((v) => v.season == season).toList();
    final inList = ref.watch(isInLibraryProvider(meta.id));

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (meta.logo != null)
          SizedBox(
            height: wide ? 120 : 84,
            child: Image.network(
              meta.logo!,
              alignment: Alignment.centerLeft,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (_, _, _) => Text(meta.name, style: t.displaySmall),
            ),
          )
        else
          Text(meta.name, style: wide ? t.displaySmall : t.headlineMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (meta.releaseInfo != null) _Pill(meta.releaseInfo!),
            if (meta.runtime != null) _Pill(meta.runtime!),
            if (meta.imdbRating != null) _Pill('★ ${meta.imdbRating}', highlight: true),
            for (final g in meta.genres.take(4)) _Pill(g),
          ],
        ),
        if (meta.description != null) ...[
          const SizedBox(height: 16),
          Text(meta.description!, style: t.bodyLarge?.copyWith(color: VvColors.textMuted, height: 1.5)),
        ],
        if (meta.directors.isNotEmpty || meta.cast.isNotEmpty) ...[
          const SizedBox(height: 14),
          if (meta.directors.isNotEmpty) _Credit(tr('Realização'), meta.directors.take(3).join(', ')),
          if (meta.cast.isNotEmpty) _Credit(tr('Elenco'), meta.cast.take(6).join(', ')),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            if (!meta.isSeries)
              FilledButton.icon(
                onPressed: widget.loading ? null : () => _showSources(context, meta, null),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(_resumeLabel(meta.id, '')),
              ),
            OutlinedButton.icon(
              onPressed: () => ref.read(libraryProvider.notifier).toggle(meta),
              icon: Icon(inList ? Icons.check_rounded : Icons.add_rounded),
              label: Text(inList ? tr('Na minha lista') : tr('Minha lista')),
            ),
          ],
        ),
      ],
    );

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: wide ? 420 : 300,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(meta.background ?? meta.poster, alignment: Alignment.topCenter),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x80050409), Color(0x000A0810), VvColors.canvas],
                      stops: [0, 0.35, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          sliver: SliverToBoxAdapter(
            child: Transform.translate(
              offset: Offset(0, wide ? -120 : -60),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _Poster(meta.poster, width: 220),
                        const SizedBox(width: 32),
                        Expanded(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: info)),
                      ],
                    )
                  : info,
            ),
          ),
        ),
        if (widget.loading)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: LoadingView())),
        if (meta.isSeries) ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Text(tr('Episódios'), style: t.titleLarge),
                  const Spacer(),
                  if (seasons.length > 1)
                    DropdownButton<int>(
                      value: season,
                      underline: const SizedBox.shrink(),
                      borderRadius: BorderRadius.circular(14),
                      dropdownColor: VvColors.surfaceHigh,
                      items: [
                        for (final s in seasons)
                          DropdownMenuItem(value: s, child: Text(s == 0 ? tr('Especiais') : tr('Temporada {n}', {'n': s}))),
                      ],
                      onChanged: (s) => setState(() => _season = s),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 40),
            sliver: SliverList.builder(
              itemCount: episodes.length,
              itemBuilder: (_, i) => _EpisodeTile(
                meta: meta,
                video: episodes[i],
                selected: _episode?.id == episodes[i].id,
                onTap: () {
                  setState(() => _episode = episodes[i]);
                  _showSources(context, meta, episodes[i]);
                },
              ),
            ),
          ),
        ] else
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }

  String _resumeLabel(String contentId, String videoId) {
    final progress = ref.watch(progressProvider((contentId: contentId, videoId: videoId)));
    if (progress != null && progress.resumable) {
      return tr('Continuar ({time})', {'time': formatDuration(Duration(milliseconds: progress.positionMs))});
    }
    return tr('Ver agora');
  }

  void _showSources(BuildContext context, MetaDetail meta, MetaVideo? video) {
    final wide = VvLayout.isWide(context);
    final title = video == null ? tr('Fontes') : '${video.label} · ${video.title}';
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge, maxLines: 2),
          const SizedBox(height: 4),
          Text(tr('Escolhe uma fonte para reproduzir.'), style: Theme.of(context).textTheme.bodySmall),
          Expanded(child: StreamsPanel(meta: meta, video: video)),
        ],
      ),
    );
    if (wide) {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 640),
            child: Padding(padding: const EdgeInsets.only(top: 24), child: content),
          ),
        ),
      );
    } else {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => SizedBox(height: MediaQuery.sizeOf(context).height * 0.75, child: content),
      );
    }
  }
}

class _EpisodeTile extends ConsumerWidget {
  const _EpisodeTile({required this.meta, required this.video, required this.onTap, this.selected = false});

  final MetaDetail meta;
  final MetaVideo video;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final progress = ref.watch(progressProvider((contentId: meta.id, videoId: video.id)));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? VvColors.surfaceHigher : VvColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                SizedBox(
                  width: 150,
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          NetImage(video.thumbnail ?? meta.background),
                          if (progress != null)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: LinearProgressIndicator(
                                value: progress.completed ? 1 : progress.progress,
                                minHeight: 3,
                                backgroundColor: Colors.black54,
                                color: VvColors.pink,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(video.label, style: t.labelMedium?.copyWith(color: VvColors.pink)),
                      Text(video.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (video.overview != null)
                        Text(video.overview!, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const Icon(Icons.play_circle_outline_rounded, color: VvColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster(this.url, {required this.width});

  final String? url;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 30, offset: Offset(0, 14))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(aspectRatio: 2 / 3, child: NetImage(url)),
        ),
      );
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.highlight = false});

  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: highlight ? VvColors.warning.withValues(alpha: 0.16) : VvColors.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: VvColors.stroke),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: highlight ? VvColors.warning : VvColors.text,
                fontWeight: FontWeight.w600,
              ),
        ),
      );
}

class _Credit extends StatelessWidget {
  const _Credit(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: '$label  ', style: const TextStyle(color: VvColors.textFaint)),
            TextSpan(text: value, style: const TextStyle(color: VvColors.textMuted)),
          ]),
        ),
      );
}

/// `1:02:03` / `12:34`.
String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(h > 0 ? 2 : 1, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}
