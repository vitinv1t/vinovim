import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/i18n/i18n.dart';
import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/features/library/continue_watching_row.dart';
import 'package:vinovim/features/library/library_models.dart';
import 'package:vinovim/features/library/library_repository.dart';
import 'package:vinovim/features/library/watch_progress_models.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';

enum _View { saved, history }

enum _Sort {
  recent,
  title,
  year;

  String get label => switch (this) {
        _Sort.recent => tr('Adicionados recentemente'),
        _Sort.title => tr('Título (A–Z)'),
        _Sort.year => tr('Ano de lançamento'),
      };
}

/// Saved titles ("Minha lista") and viewing history of the active profile.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  _View _view = _View.saved;
  _Sort _sort = _Sort.recent;
  String? _type;

  @override
  Widget build(BuildContext context) {
    final pad = VvLayout.hPad(context);
    final t = Theme.of(context).textTheme;
    final wide = VvLayout.isWide(context);
    final library = ref.watch(libraryProvider);
    final history = ref.watch(watchProgressProvider).value ?? const <WatchProgress>[];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: library.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(libraryProvider)),
          data: (items) => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, (wide ? 40 : 20) + VvLayout.topInset(context), pad, 0),
                sliver: SliverToBoxAdapter(
                  child: Text(tr('Biblioteca'), style: wide ? t.displaySmall : t.headlineLarge),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, 16, pad, 0),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _Segment(label: tr('Guardados'), selected: _view == _View.saved, onTap: () => setState(() => _view = _View.saved)),
                      _Segment(label: tr('Histórico'), selected: _view == _View.history, onTap: () => setState(() => _view = _View.history)),
                    ],
                  ),
                ),
              ),
              ..._view == _View.saved ? _saved(context, items, history) : _history(context, history),
              SliverToBoxAdapter(child: SizedBox(height: VvLayout.endSpace(context))),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _saved(BuildContext context, List<LibraryItem> items, List<WatchProgress> history) {
    final pad = VvLayout.hPad(context);
    if (items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: MascotMessage(
            image: VvAssets.viniLove,
            compact: true,
            title: tr('Ainda não guardaste nada'),
            message: tr('Usa “Minha lista” num filme ou série para o encontrares aqui.'),
            action: FilledButton(onPressed: () => context.go('/discover'), child: Text(tr('Descobrir'))),
          ),
        ),
      ];
    }
    final watched = {
      for (final e in history)
        if (e.completed && e.type != 'series') e.contentId,
    };
    final types = items.map((i) => i.type).toSet().toList()..sort();
    final shown = (_type == null ? [...items] : items.where((i) => i.type == _type).toList())..sort(_compare);
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(pad, 18, pad, 0),
        sliver: SliverToBoxAdapter(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _SortMenu(value: _sort, onChanged: (s) => setState(() => _sort = s)),
              if (types.length > 1) ...[
                const SizedBox(width: 4),
                ChoiceChip(label: Text(tr('Tudo')), selected: _type == null, onSelected: (_) => setState(() => _type = null)),
                for (final type in types)
                  ChoiceChip(
                    label: Text(contentTypeLabel(type)),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SectionHeader(tr('Minha lista'), subtitle: countLabel(shown.length, '{n} título', '{n} títulos')),
      ),
      _grid(
        context,
        shown.length,
        (i) => PosterCard(meta: shown[i].toMeta(), width: double.infinity, watched: watched.contains(shown[i].contentId)),
      ),
    ];
  }

  int _compare(LibraryItem a, LibraryItem b) => switch (_sort) {
        _Sort.recent => b.addedAt.compareTo(a.addedAt),
        _Sort.title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        _Sort.year => (b.releaseInfo ?? '').compareTo(a.releaseInfo ?? ''),
      };

  List<Widget> _history(BuildContext context, List<WatchProgress> history) {
    // Latest entry per title.
    final seen = <String>{};
    final latest = [
      for (final e in history)
        if (seen.add(e.contentId)) e,
    ];
    if (latest.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: MascotMessage(
            image: VvAssets.viniSleepy,
            compact: true,
            title: tr('Sem histórico'),
            message: tr('O que vires aparece aqui, com o ponto onde paraste.'),
          ),
        ),
      ];
    }
    return [
      const SliverToBoxAdapter(child: ContinueWatchingRow()),
      SliverToBoxAdapter(
        child: SectionHeader(tr('Vistos recentemente'), subtitle: countLabel(latest.length, '{n} título', '{n} títulos')),
      ),
      _grid(context, latest.length, (i) {
        final e = latest[i];
        return PosterCard(
          meta: e.toMeta(),
          width: double.infinity,
          progress: e.completed ? null : e.progress,
          watched: e.completed,
          subtitle: e.subtitle.isEmpty ? null : e.subtitle,
          onLongPress: () => _confirmRemove(e),
        );
      }),
    ];
  }

  Future<void> _confirmRemove(WatchProgress e) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('Remover do histórico?')),
        content: Text(e.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Remover'))),
        ],
      ),
    );
    if (remove ?? false) await ref.read(watchProgressProvider.notifier).removeTitle(e.contentId);
  }

  Widget _grid(BuildContext context, int count, Widget Function(int) builder) =>
      SliverPosterGrid(itemCount: count, itemBuilder: (_, i) => builder(i));
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? VvColors.surfaceHigher : VvColors.surface,
          shape: StadiumBorder(side: BorderSide(color: selected ? VvColors.strokeStrong : Colors.transparent)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? VvColors.text : VvColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      );
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.value, required this.onChanged});

  final _Sort value;
  final ValueChanged<_Sort> onChanged;

  @override
  Widget build(BuildContext context) => PopupMenuButton<_Sort>(
        tooltip: tr('Ordenar'),
        initialValue: value,
        onSelected: onChanged,
        itemBuilder: (_) => [
          for (final s in _Sort.values) CheckedPopupMenuItem(value: s, checked: s == value, child: Text(s.label)),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(color: VvColors.surface, borderRadius: BorderRadius.circular(14)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value.label, style: const TextStyle(fontWeight: FontWeight.w600, color: VvColors.text)),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more_rounded, size: 20, color: VvColors.textMuted),
            ],
          ),
        ),
      );
}
