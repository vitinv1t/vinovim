import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';

import 'package:vinovim/features/library/library_repository.dart';

/// "A minha lista" plus the titles in progress.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String? _type;

  @override
  Widget build(BuildContext context) {
    final pad = VvLayout.hPad(context);
    final t = Theme.of(context).textTheme;
    final library = ref.watch(libraryProvider);
    final progress = ref.watch(continueWatchingProvider);
    return Scaffold(
      body: SafeArea(
        child: library.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(libraryProvider)),
          data: (items) {
            if (items.isEmpty && progress.isEmpty) {
              return MascotMessage(
                image: VvAssets.viniLove,
                title: 'A tua lista está vazia',
                message: 'Guarda filmes e séries com “Minha lista” para os encontrares aqui.',
                action: FilledButton(onPressed: () => context.go('/discover'), child: const Text('Explorar')),
              );
            }
            final types = items.map((i) => i.type).toSet().toList()..sort();
            final shown = _type == null ? items : items.where((i) => i.type == _type).toList();
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 24, pad, 0),
                  sliver: SliverToBoxAdapter(child: Text('Biblioteca', style: t.headlineMedium)),
                ),
                if (progress.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: SectionHeader('Continuar a ver')),
                  SliverToBoxAdapter(
                    child: PosterStrip(
                      itemCount: progress.length,
                      itemBuilder: (_, i) => _ProgressCard(index: i),
                    ),
                  ),
                ],
                SliverToBoxAdapter(
                  child: SectionHeader('Minha lista', subtitle: '${items.length} títulos'),
                ),
                if (types.length > 1)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(label: const Text('Tudo'), selected: _type == null, onSelected: (_) => setState(() => _type = null)),
                          for (final type in types)
                            ChoiceChip(
                              label: Text(contentTypeLabel(type)),
                              selected: _type == type,
                              onSelected: (_) => setState(() => _type = type),
                            ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 16, pad, 40),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 170,
                      mainAxisSpacing: 22,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.56,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (_, i) => PosterCard(meta: shown[i].toMeta(), width: double.infinity),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(continueWatchingProvider);
    if (index >= entries.length) return const SizedBox.shrink();
    final e = entries[index];
    return GestureDetector(
      onLongPress: () async {
        final remove = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Remover de “Continuar a ver”?'),
            content: Text(e.title),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remover')),
            ],
          ),
        );
        if (remove ?? false) await ref.read(watchProgressProvider.notifier).removeTitle(e.contentId);
      },
      child: PosterCard(meta: e.toMeta(), progress: e.progress, subtitle: e.subtitle.isEmpty ? null : e.subtitle),
    );
  }
}
