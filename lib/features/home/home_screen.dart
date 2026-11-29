import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';
import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/features/library/continue_watching_row.dart';
import 'package:vinovim/features/library/library_repository.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Home: featured carousel, "Continuar a ver" and one row per catalog.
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
              title: tr('Bem-vindo ao VINOVIM'),
              message: tr('Instala o teu primeiro addon para encheres o ecrã inicial com filmes e séries.'),
              action: FilledButton.icon(
                onPressed: () => context.push('/addons'),
                icon: const Icon(Icons.extension_rounded),
                label: Text(tr('Instalar addon')),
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
                SliverToBoxAdapter(child: _HeroCarousel(catalog: list.first)),
                const SliverToBoxAdapter(child: ContinueWatchingRow()),
                SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => CatalogRow(catalog: list[i]),
                ),
                SliverToBoxAdapter(child: SizedBox(height: VvLayout.endSpace(context))),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Up to eight titles of the first catalog, rotating every few seconds.
class _HeroCarousel extends ConsumerStatefulWidget {
  const _HeroCarousel({required this.catalog});

  final CatalogRef catalog;

  @override
  ConsumerState<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends ConsumerState<_HeroCarousel> {
  static const Duration _interval = Duration(seconds: 9);

  final _controller = PageController();
  Timer? _timer;
  int _index = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_interval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || _count < 2 || !_controller.hasClients) return;
    unawaited(_controller.animateToPage(
      (_index + 1) % _count,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
    ));
  }

  /// Manual selection restarts the rotation timer.
  void _goTo(int page) {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => _advance());
    if (!_controller.hasClients) return;
    unawaited(_controller.animateToPage(page, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(catalogPageProvider((key: widget.catalog.key, skip: 0, genre: null)));
    final items = page.value ?? const <MetaPreview>[];
    final withArt = items.where((m) => m.background != null).take(8).toList();
    final featured = withArt.isNotEmpty ? withArt : items.take(1).toList();
    _count = featured.length;
    final size = MediaQuery.sizeOf(context);
    final wide = VvLayout.isWide(context);
    final height = wide ? (size.height * 0.68).clamp(460.0, 680.0) : (size.height * 0.66).clamp(500.0, 640.0);
    if (featured.isEmpty) {
      return SizedBox(height: height, child: page.isLoading ? const LoadingView() : null);
    }
    if (_index >= featured.length) _index = 0;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: featured.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => _HeroPage(meta: featured[i]),
          ),
          if (featured.length > 1)
            Positioned(
              left: wide ? VvLayout.hPad(context) : 0,
              right: wide ? null : 0,
              bottom: wide ? 26 : 12,
              child: _Dots(count: featured.length, index: _index, onTap: _goTo, center: !wide),
            ),
        ],
      ),
    );
  }
}

class _HeroPage extends ConsumerWidget {
  const _HeroPage({required this.meta});

  final MetaPreview meta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = VvLayout.isWide(context);
    final t = Theme.of(context).textTheme;
    final inList = ref.watch(isInLibraryProvider(meta.id));
    final info = [
      typeSingular(meta.type),
      ...meta.genres.take(wide ? 3 : 1),
      ?meta.releaseInfo,
    ].join('  •  ');
    final logo = meta.logo;
    final Widget title = logo != null
        ? SizedBox(
            height: wide ? 120 : 96,
            child: Image.network(
              logo,
              alignment: wide ? Alignment.centerLeft : Alignment.center,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (_, _, _) => _TitleText(meta.name, wide: wide),
            ),
          )
        : _TitleText(meta.name, wide: wide);
    final details = FilledButton(
      onPressed: () => openDetails(context, meta),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        minimumSize: Size(wide ? 0 : 190, 52),
        padding: const EdgeInsets.symmetric(horizontal: 28),
        shape: const StadiumBorder(),
      ),
      child: Text(tr('Ver detalhes')),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        NetImage(meta.background ?? meta.poster, alignment: Alignment.topCenter),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [Color(0x80050409), Color(0x00050409), Color(0xB30A0810), VvColors.canvas],
              stops: wide ? const [0, 0.25, 0.75, 1] : const [0, 0.2, 0.62, 0.96],
            ),
          ),
        ),
        if (wide)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xD90A0810), Color(0x000A0810)], stops: [0, 0.65]),
            ),
          ),
        if (wide)
          Positioned(
            left: VvLayout.hPad(context),
            bottom: 64,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  title,
                  const SizedBox(height: 14),
                  Text(info, style: t.titleSmall?.copyWith(color: VvColors.text)),
                  if (meta.description != null) ...[
                    const SizedBox(height: 10),
                    Text(meta.description!, maxLines: 3, overflow: TextOverflow.ellipsis, style: t.bodyMedium),
                  ],
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      details,
                      OutlinedButton.icon(
                        onPressed: () => ref.read(libraryProvider.notifier).toggle(meta),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52), shape: const StadiumBorder()),
                        icon: Icon(inList ? Icons.check_rounded : Icons.add_rounded),
                        label: Text(inList ? tr('Na minha lista') : tr('Minha lista')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          Positioned(
            left: 24,
            right: 24,
            bottom: 44,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                title,
                const SizedBox(height: 14),
                Text(info, textAlign: TextAlign.center, style: t.titleSmall?.copyWith(color: VvColors.text)),
                const SizedBox(height: 18),
                details,
              ],
            ),
          ),
      ],
    );
  }
}

class _TitleText extends StatelessWidget {
  const _TitleText(this.text, {required this.wide});

  final String text;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: wide ? TextAlign.start : TextAlign.center,
      style: (wide ? t.displaySmall : t.headlineLarge)?.copyWith(
        shadows: const [Shadow(color: Color(0x99000000), blurRadius: 18)],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.onTap, required this.center});

  final int count;
  final int index;
  final ValueChanged<int> onTap;
  final bool center;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: center ? MainAxisAlignment.center : MainAxisAlignment.start,
        mainAxisSize: center ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Semantics(
              button: true,
              label: tr('Destaque {i} de {n}', {'i': i + 1, 'n': count}),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: i == index ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == index ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

/// Singular Portuguese label of a content type ("Filme", "Série").
String typeSingular(String type) => switch (type) {
      'movie' => tr('Filme'),
      'series' => tr('Série'),
      'channel' => tr('Canal'),
      'tv' => 'TV',
      'anime' => tr('Anime'),
      _ => type.isEmpty ? tr('Título') : '${type[0].toUpperCase()}${type.substring(1)}',
    };
