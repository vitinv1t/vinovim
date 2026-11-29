import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/addons_engine/addon_http_client.dart';

import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';

/// "Explorar": browse any catalog with type, catalog and genre filters and
/// endless scrolling.
class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key, this.initialKey});

  final String? initialKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogs = ref.watch(browsableCatalogsProvider);
    return Scaffold(
      body: SafeArea(
        child: catalogs.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(browsableCatalogsProvider)),
          data: (list) => list.isEmpty
              ? MascotMessage(
                  image: VvAssets.viniHmm,
                  title: 'Ainda não há catálogos',
                  message: 'Instala um addon com catálogos para começares a explorar.',
                  action: FilledButton(onPressed: () => context.push('/addons'), child: const Text('Gerir addons')),
                )
              : _CatalogBrowser(catalogs: list, initialKey: initialKey),
        ),
      ),
    );
  }
}

class _CatalogBrowser extends ConsumerStatefulWidget {
  const _CatalogBrowser({required this.catalogs, this.initialKey});

  final List<CatalogRef> catalogs;
  final String? initialKey;

  @override
  ConsumerState<_CatalogBrowser> createState() => _CatalogBrowserState();
}

class _CatalogBrowserState extends ConsumerState<_CatalogBrowser> {
  late String _type;
  late CatalogRef _catalog;
  String? _genre;

  final _items = <MetaPreview>[];
  final _ids = <String>{};
  bool _loading = false;
  bool _done = false;
  Object? _error;
  int _generation = 0;
  final _scroll = ScrollController();

  List<String> get _types {
    final out = <String>[];
    for (final c in widget.catalogs) {
      if (!out.contains(c.catalog.type)) out.add(c.catalog.type);
    }
    return out;
  }

  List<CatalogRef> get _ofType => widget.catalogs.where((c) => c.catalog.type == _type).toList();

  @override
  void initState() {
    super.initState();
    final initial = widget.catalogs.where((c) => c.key == widget.initialKey);
    _catalog = initial.isNotEmpty ? initial.first : widget.catalogs.first;
    _type = _catalog.catalog.type;
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void didUpdateWidget(covariant _CatalogBrowser old) {
    super.didUpdateWidget(old);
    if (widget.initialKey != null && widget.initialKey != old.initialKey) {
      final match = widget.catalogs.where((c) => c.key == widget.initialKey);
      if (match.isNotEmpty) {
        _catalog = match.first;
        _type = _catalog.catalog.type;
        _genre = null;
        _reload();
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 900) _loadMore();
  }

  void _reload() {
    _generation++;
    setState(() {
      _items.clear();
      _ids.clear();
      _done = false;
      _error = null;
      _loading = false;
    });
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || _done) return;
    final generation = _generation;
    setState(() => _loading = true);
    try {
      final page = await ref
          .read(addonHttpClientProvider)
          .catalog(_catalog.addon, _catalog.catalog, skip: _items.length, genre: _genre);
      if (!mounted || generation != _generation) return;
      final fresh = page.where((m) => _ids.add(m.id)).toList();
      setState(() {
        _items.addAll(fresh);
        _done = fresh.isEmpty;
        _loading = false;
      });
    } on Exception catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pad = VvLayout.hPad(context);
    final genres = _catalog.catalog.genres;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, 24, pad, 8),
          sliver: SliverToBoxAdapter(child: Text('Explorar', style: t.headlineMedium)),
        ),
        SliverToBoxAdapter(
          child: _ChipRow(
            children: [
              for (final type in _types)
                ChoiceChip(
                  label: Text(contentTypeLabel(type)),
                  selected: type == _type,
                  onSelected: (_) {
                    if (type == _type) return;
                    _type = type;
                    _catalog = _ofType.first;
                    _genre = null;
                    _reload();
                  },
                ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: _ChipRow(
            children: [
              for (final c in _ofType)
                ChoiceChip(
                  label: Text(_ofType.where((o) => o.title == c.title).length > 1
                      ? '${c.title} · ${c.addon.manifest.name}'
                      : c.title),
                  selected: c.key == _catalog.key,
                  onSelected: (_) {
                    if (c.key == _catalog.key) return;
                    _catalog = c;
                    _genre = null;
                    _reload();
                  },
                ),
            ],
          ),
        ),
        if (genres.isNotEmpty)
          SliverToBoxAdapter(
            child: _ChipRow(
              children: [
                FilterChip(
                  label: const Text('Todos os géneros'),
                  selected: _genre == null,
                  onSelected: (_) {
                    if (_genre == null) return;
                    _genre = null;
                    _reload();
                  },
                ),
                for (final g in genres)
                  FilterChip(
                    label: Text(g),
                    selected: g == _genre,
                    onSelected: (_) {
                      _genre = g == _genre ? null : g;
                      _reload();
                    },
                  ),
              ],
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, 20, pad, 32),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 170,
              mainAxisSpacing: 22,
              crossAxisSpacing: 16,
              childAspectRatio: 0.56,
            ),
            itemCount: _items.length,
            itemBuilder: (_, i) => PosterCard(meta: _items[i], width: double.infinity),
          ),
        ),
        SliverToBoxAdapter(child: _footer()),
      ],
    );
  }

  Widget _footer() {
    if (_error != null) {
      return SizedBox(
        height: _items.isEmpty ? 420 : 260,
        child: ErrorView(error: _error!, compact: true, onRetry: () {
          setState(() => _error = null);
          _loadMore();
        }),
      );
    }
    if (_loading) return const SizedBox(height: 120, child: LoadingView());
    if (_done && _items.isEmpty) {
      return const SizedBox(
        height: 380,
        child: MascotMessage(image: VvAssets.viniSleepy, compact: true, title: 'Nada por aqui', message: 'Este catálogo não tem títulos para este filtro.'),
      );
    }
    return const SizedBox(height: 40);
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: VvLayout.hPad(context), vertical: 6),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => children[i],
        ),
      );
}
