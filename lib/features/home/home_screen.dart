import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';
import 'package:vinovim/features/library/library_repository.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';

/// Home: hero, "Continuar a ver" and one row per catalog.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogs = ref.watch(browsableCatalogsProvider);
    return Scaffold(
      body: catalogs.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(browsableCatalogsProvider)),
        data: (list) {
          if (list.isEmpty) {
            return MascotMessage(
              image: VvAssets.viniPopcorn,
              title: 'Bem-vindo ao VINOVIM',
              message: 'Instala o teu primeiro addon para encheres o ecrã inicial com filmes e séries.',
              action: FilledButton.icon(
                onPressed: () => context.push('/addons'),
                icon: const Icon(Icons.extension_rounded),
                label: const Text('Instalar addon'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(catalogPageProvider);
              await ref.read(browsableCatalogsProvider.future);
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _Hero(catalog: list.first)),
                const SliverToBoxAdapter(child: _ContinueWatching()),
                SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => CatalogRow(catalog: list[i]),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.catalog});

  final CatalogRef catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(catalogPageProvider((key: catalog.key, skip: 0, genre: null)));
    final items = page.value ?? const <MetaPreview>[];
    final candidates = items.where((m) => m.background != null);
    final MetaPreview? meta = candidates.isNotEmpty ? candidates.first : (items.isNotEmpty ? items.first : null);
    final wide = VvLayout.isWide(context);
    final height = wide ? 520.0 : 440.0;
    if (meta == null) return SizedBox(height: height, child: page.isLoading ? const LoadingView() : null);
    final t = Theme.of(context).textTheme;
    final inList = ref.watch(isInLibraryProvider(meta.id));
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(meta.background ?? meta.poster, alignment: Alignment.topCenter),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66050409), Color(0x00050409), Color(0xCC0A0810), VvColors.canvas],
                stops: [0, 0.3, 0.78, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xE60A0810), Color(0x000A0810)],
                stops: [0, 0.7],
              ),
            ),
          ),
          Positioned(
            left: VvLayout.hPad(context),
            right: VvLayout.hPad(context),
            bottom: 28,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: VvColors.brandHorizontal,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('EM DESTAQUE', style: t.labelSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  ),
                  const SizedBox(height: 14),
                  if (meta.logo != null)
                    SizedBox(
                      height: wide ? 110 : 80,
                      child: Image.network(
                        meta.logo!,
                        alignment: Alignment.centerLeft,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                        errorBuilder: (_, _, _) => Text(meta.name, style: t.displaySmall),
                      ),
                    )
                  else
                    Text(meta.name, style: wide ? t.displaySmall : t.headlineMedium, maxLines: 2),
                  const SizedBox(height: 10),
                  Text(
                    [meta.releaseInfo, if (meta.imdbRating != null) '★ ${meta.imdbRating}', ...meta.genres.take(3)]
                        .whereType<String>()
                        .join('  ·  '),
                    style: t.bodyMedium?.copyWith(color: VvColors.text),
                  ),
                  if (meta.description != null) ...[
                    const SizedBox(height: 8),
                    Text(meta.description!, maxLines: wide ? 3 : 2, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
                  ],
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () => openDetails(context, meta),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Ver agora'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => ref.read(libraryProvider.notifier).toggle(meta),
                        icon: Icon(inList ? Icons.check_rounded : Icons.add_rounded),
                        label: Text(inList ? 'Na minha lista' : 'Minha lista'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueWatching extends ConsumerWidget {
  const _ContinueWatching();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(continueWatchingProvider);
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Continuar a ver'),
        PosterStrip(
          itemCount: entries.length,
          itemBuilder: (_, i) {
            final e = entries[i];
            return PosterCard(
              meta: e.toMeta(),
              progress: e.progress,
              subtitle: e.subtitle.isEmpty ? null : e.subtitle,
            );
          },
        ),
      ],
    );
  }
}
