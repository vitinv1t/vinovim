import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';

import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';

/// Opens the details page of a title.
void openDetails(BuildContext context, MetaPreview meta) {
  context.push('/details/${Uri.encodeComponent(meta.type)}/${Uri.encodeComponent(meta.id)}', extra: meta);
}

/// Poster with title, hover lift on desktop and an optional progress bar.
class PosterCard extends StatefulWidget {
  const PosterCard({
    super.key,
    required this.meta,
    this.width = VvLayout.posterWidth,
    this.progress,
    this.subtitle,
    this.onTap,
  });

  final MetaPreview meta;
  final double width;
  final double? progress;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final meta = widget.meta;
    final sub = widget.subtitle ?? meta.releaseInfo;
    return SizedBox(
      width: widget.width,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap ?? () => openDetails(context, meta),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedScale(
                scale: _hover ? 1.04 : 1,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _hover ? VvColors.violet : VvColors.stroke, width: _hover ? 1.6 : 1),
                      boxShadow: _hover
                          ? [BoxShadow(color: VvColors.violet.withValues(alpha: 0.35), blurRadius: 22, offset: const Offset(0, 8))]
                          : const [],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          NetImage(meta.poster),
                          if (widget.progress != null)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: LinearProgressIndicator(
                                value: widget.progress,
                                minHeight: 4,
                                backgroundColor: Colors.black54,
                                color: VvColors.pink,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(meta.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
              if (sub != null && sub.isNotEmpty)
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal strip of posters.
class PosterStrip extends StatelessWidget {
  const PosterStrip({super.key, required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  static const double height = VvLayout.posterWidth * 1.5 + 52;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: VvLayout.hPad(context)),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(width: 16),
          itemBuilder: itemBuilder,
        ),
      );
}

/// Placeholder strip while a catalog loads.
class PosterStripSkeleton extends StatelessWidget {
  const PosterStripSkeleton({super.key});

  @override
  Widget build(BuildContext context) => PosterStrip(
        itemCount: 8,
        itemBuilder: (_, _) => SizedBox(
          width: VvLayout.posterWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: VvColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(width: 100, height: 12, color: VvColors.surfaceHigh),
            ],
          ),
        ),
      );
}

/// One catalog as a titled row (home screen).
class CatalogRow extends ConsumerWidget {
  const CatalogRow({super.key, required this.catalog});

  final CatalogRef catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(catalogPageProvider((key: catalog.key, skip: 0, genre: null)));
    final typeLabel = contentTypeLabel(catalog.catalog.type);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          catalog.title,
          subtitle: '$typeLabel · ${catalog.addon.manifest.name}',
          trailing: TextButton(
            onPressed: () => context.go('/discover?key=${Uri.encodeComponent(catalog.key)}'),
            child: const Text('Ver tudo'),
          ),
        ),
        page.when(
          loading: () => const PosterStripSkeleton(),
          error: (e, _) => Padding(
            padding: EdgeInsets.symmetric(horizontal: VvLayout.hPad(context)),
            child: Text('Não foi possível carregar: ${describeError(e)}',
                style: Theme.of(context).textTheme.bodySmall),
          ),
          data: (items) => items.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(horizontal: VvLayout.hPad(context)),
                  child: Text('Sem títulos neste catálogo.', style: Theme.of(context).textTheme.bodySmall),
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

/// Portuguese label of a content type.
String contentTypeLabel(String type) => switch (type) {
      'movie' => 'Filmes',
      'series' => 'Séries',
      'channel' => 'Canais',
      'tv' => 'TV',
      'anime' => 'Anime',
      _ => type.isEmpty ? 'Outros' : '${type[0].toUpperCase()}${type.substring(1)}',
    };
