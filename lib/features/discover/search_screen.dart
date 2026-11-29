import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/engines/metadata_engine/catalog_repository.dart';

import 'package:vinovim/engines/metadata_engine/search_repository.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Searches every addon catalog that supports search.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final pad = VvLayout.hPad(context);
    final searchable = ref.watch(searchableCatalogsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 24 + VvLayout.topInset(context), pad, 8),
              child: Text(tr('Pesquisar'), style: Theme.of(context).textTheme.headlineMedium),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: TextField(
                  controller: _controller,
                  autofocus: VvLayout.isWide(context),
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  onSubmitted: (v) {
                    _debounce?.cancel();
                    setState(() => _query = v.trim());
                  },
                  decoration: InputDecoration(
                    hintText: tr('Filmes, séries, canais…'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('Limpar'),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _controller.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: searchable.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(searchableCatalogsProvider)),
                data: (catalogs) {
                  if (catalogs.isEmpty) {
                    return MascotMessage(
                      image: VvAssets.viniHmm,
                      title: tr('Pesquisa indisponível'),
                      message: tr('Nenhum addon instalado permite pesquisar. Instala um addon com catálogos pesquisáveis.'),
                      action: FilledButton(onPressed: () => context.push('/addons'), child: Text(tr('Gerir addons'))),
                    );
                  }
                  if (_query.length < 2) {
                    return MascotMessage(
                      image: VvAssets.viniCinema,
                      title: tr('O que vamos ver?'),
                      message: tr('Escreve pelo menos duas letras para pesquisar, ou explora os catálogos por género.'),
                      action: OutlinedButton.icon(
                        onPressed: () => context.go('/discover'),
                        icon: const Icon(Icons.explore_rounded),
                        label: Text(tr('Descobrir catálogos')),
                      ),
                    );
                  }
                  return _Results(query: _query);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchProvider(query));
    return results.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(searchProvider(query))),
      data: (groups) {
        final withResults = groups.where((g) => g.results.isNotEmpty).toList();
        if (withResults.isEmpty) {
          return MascotMessage(
            image: VvAssets.viniSad,
            title: tr('Sem resultados'),
            message: tr('Não encontrámos nada para “{query}”.', {'query': query}),
          );
        }
        return ListView.builder(
          padding: EdgeInsets.only(bottom: VvLayout.endSpace(context)),
          itemCount: withResults.length,
          itemBuilder: (_, i) {
            final g = withResults[i];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  '${contentTypeLabel(g.catalog.catalog.type)} · ${g.catalog.title}',
                  subtitle: g.catalog.addon.manifest.name,
                ),
                PosterStrip(
                  itemCount: g.results.length,
                  itemBuilder: (_, j) => PosterCard(meta: g.results[j]),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
