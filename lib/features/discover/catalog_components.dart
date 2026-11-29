import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/i18n/i18n.dart';
import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';

/// Opens the details page of a title.
void openDetails(BuildContext context, MetaPreview meta) {
  context.push('/details/${Uri.encodeComponent(meta.type)}/${Uri.encodeComponent(meta.id)}', extra: meta);
}

/// Space between the poster and its focus ring.
const double _ringGap = 3;

/// Height of a poster card of [width], text included.
double posterCardHeight(BuildContext context, double width) {
  final scale = MediaQuery.textScalerOf(context);
  return width * 1.5 + _ringGap * 2 + 12 + scale.scale(16) * 1.4 + scale.scale(13) * 1.45 + 6;
}

/// Poster with title and year. Hover (mouse) and focus (keyboard, remote)
/// draw the brand ring; Enter/Space open the title.
class PosterCard extends StatefulWidget {
  const PosterCard({
    super.key,
    required this.meta,
    this.width,
    this.progress,
    this.subtitle,
    this.watched = false,
    this.onTap,
    this.onLongPress,
  });

  final MetaPreview meta;

  /// Fixed width; null uses the row size for this screen, `double.infinity`
  /// fills the parent (grids).
  final double? width;
  final double? progress;
  final String? subtitle;

  /// Shows the "watched" check.
  final bool watched;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool _hover = false;
  bool _focus = false;

  void _open() => (widget.onTap ?? () => openDetails(context, widget.meta))();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final meta = widget.meta;
    final sub = widget.subtitle ?? meta.releaseInfo;
    final active = _hover || _focus;
    final card = FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _open())},
      child: GestureDetector(
        onTap: _open,
        onLongPress: widget.onLongPress,
        onSecondaryTap: widget.onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(_ringGap),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: active ? VvColors.pink : Colors.transparent, width: 2),
              ),
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: VvColors.surfaceHigh),
                      NetImage(meta.poster),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.fromBorderSide(BorderSide(color: VvColors.stroke)),
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                      ),
                      if (widget.watched)
                        const Positioned(top: 10, right: 10, child: _WatchedBadge()),
                      if (widget.progress != null)
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: widget.progress,
                              minHeight: 3,
                              backgroundColor: Colors.white24,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _ringGap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meta.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.4, fontSize: 16)),
                  if (sub != null && sub.isNotEmpty)
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(fontSize: 13, height: 1.45, letterSpacing: 0.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final width = widget.width ?? VvLayout.posterWidthOf(context);
    return width.isInfinite ? card : SizedBox(width: width, child: card);
  }
}

class _WatchedBadge extends StatelessWidget {
  const _WatchedBadge();

  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 17, color: Colors.black),
      );
}

/// Horizontal strip of posters sized for the current screen.
class PosterStrip extends StatelessWidget {
  const PosterStrip({super.key, required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final pad = VvLayout.hPad(context);
    return SizedBox(
      height: posterCardHeight(context, VvLayout.posterWidthOf(context)),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: pad - _ringGap),
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(width: VvLayout.isWide(context) ? 18 : 10),
        itemBuilder: itemBuilder,
      ),
    );
  }
}

/// Grid of poster cards that fills the width: rows keep the row poster size
/// and the cell height follows the card (poster, ring and two text lines).
class SliverPosterGrid extends StatelessWidget {
  const SliverPosterGrid({super.key, required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final pad = VvLayout.hPad(context);
    final wide = VvLayout.isWide(context);
    final spacing = wide ? 18.0 : 10.0;
    final extent = VvLayout.posterWidthOf(context) + spacing;
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: pad - _ringGap),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.crossAxisExtent / extent).floor().clamp(2, 10);
          final itemWidth = (constraints.crossAxisExtent - spacing * (columns - 1)) / columns;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: spacing,
              mainAxisSpacing: wide ? 22 : 16,
              mainAxisExtent: posterCardHeight(context, itemWidth),
            ),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        },
      ),
    );
  }
}

/// Placeholder strip while a catalog loads.
class PosterStripSkeleton extends StatelessWidget {
  const PosterStripSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final width = VvLayout.posterWidthOf(context);
    return PosterStrip(
      itemCount: 8,
      itemBuilder: (_, _) => SizedBox(
        width: width,
        child: Padding(
          padding: const EdgeInsets.all(_ringGap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: VvColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: width * 0.7,
                height: 12,
                decoration: BoxDecoration(color: VvColors.surfaceHigh, borderRadius: BorderRadius.circular(6)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Ver tudo" action of a section: text on desktop, a round chevron on phones.
class SeeAllButton extends StatelessWidget {
  const SeeAllButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (VvLayout.isWide(context)) {
      return TextButton(
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(tr('Ver tudo')), const SizedBox(width: 2), const Icon(Icons.chevron_right_rounded, size: 20)],
        ),
      );
    }
    return IconButton(
      tooltip: tr('Ver tudo'),
      onPressed: onPressed,
      style: IconButton.styleFrom(backgroundColor: VvColors.surfaceHigh, foregroundColor: VvColors.text),
      icon: const Icon(Icons.chevron_right_rounded),
    );
  }
}

/// One catalog as a titled row (home screen).
class CatalogRow extends ConsumerWidget {
  const CatalogRow({super.key, required this.catalog});

  final CatalogRef catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(catalogPageProvider((key: catalog.key, skip: 0, genre: null)));
    final typeLabel = contentTypeLabel(catalog.catalog.type);
    final pad = VvLayout.hPad(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          tr('{title} · {type}', {'title': catalog.title, 'type': typeLabel}),
          subtitle: tr('de {addon}', {'addon': catalog.addon.manifest.name}),
          trailing: SeeAllButton(
            onPressed: () => context.go('/discover?key=${Uri.encodeComponent(catalog.key)}'),
          ),
        ),
        page.when(
          loading: () => const PosterStripSkeleton(),
          error: (e, _) => Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Text(tr('Não foi possível carregar: {error}', {'error': describeError(e)}),
                style: Theme.of(context).textTheme.bodySmall),
          ),
          data: (items) => items.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(horizontal: pad),
                  child: Text(tr('Sem títulos neste catálogo.'), style: Theme.of(context).textTheme.bodySmall),
                )
              : PosterStrip(
                  itemCount: items.length,
                  itemBuilder: (_, i) => PosterCard(meta: items[i]),
                ),
        ),
      ],
    );
  }
}

/// Label of a content type in the interface language.
String contentTypeLabel(String type) => switch (type) {
      'movie' => tr('Filmes'),
      'series' => tr('Séries'),
      'channel' => tr('Canais'),
      'tv' => tr('TV'),
      'anime' => tr('Anime'),
      _ => type.isEmpty ? tr('Outros') : '${type[0].toUpperCase()}${type.substring(1)}',
    };
