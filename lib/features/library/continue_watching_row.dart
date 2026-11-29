import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_repository.dart';
import 'package:vinovim/features/discover/catalog_components.dart';
import 'package:vinovim/features/library/watch_progress_models.dart';
import 'package:vinovim/features/library/watch_progress_repository.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// "Continuar a ver": landscape cards with the time left. Hidden when empty.
class ContinueWatchingRow extends ConsumerWidget {
  const ContinueWatchingRow({super.key});

  static double cardWidth(BuildContext context) {
    if (VvLayout.isWide(context)) return 360;
    return ((MediaQuery.sizeOf(context).width - 36) * 0.78).clamp(240.0, 320.0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(continueWatchingProvider);
    if (entries.isEmpty) return const SizedBox.shrink();
    final width = cardWidth(context);
    final pad = VvLayout.hPad(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(tr('Continuar a ver')),
        SizedBox(
          height: width * 9 / 16,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pad),
            itemCount: entries.length,
            separatorBuilder: (_, _) => SizedBox(width: VvLayout.isWide(context) ? 18 : 12),
            itemBuilder: (_, i) => SizedBox(width: width, child: ContinueCard(entry: entries[i])),
          ),
        ),
      ],
    );
  }
}

/// One title in progress. Long press (or right click) removes it.
class ContinueCard extends ConsumerStatefulWidget {
  const ContinueCard({super.key, required this.entry});

  final WatchProgress entry;

  @override
  ConsumerState<ContinueCard> createState() => _ContinueCardState();
}

class _ContinueCardState extends ConsumerState<ContinueCard> {
  bool _hover = false;
  bool _focus = false;

  Future<void> _remove() async {
    final e = widget.entry;
    final remove = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('Remover de “Continuar a ver”?')),
        content: Text(e.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Remover'))),
        ],
      ),
    );
    if (remove ?? false) await ref.read(watchProgressProvider.notifier).removeTitle(e.contentId);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final t = Theme.of(context).textTheme;
    // The landscape artwork comes from the title's details (cached per title).
    final background = ref.watch(metaDetailProvider((type: e.type, id: e.contentId))).value?.background;
    final left = timeLeftLabel(e);
    final active = _hover || _focus;
    void open() => openDetails(context, e.toMeta());
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => open())},
      child: GestureDetector(
        onTap: open,
        onLongPress: _remove,
        onSecondaryTap: _remove,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: active ? VvColors.pink : VvColors.stroke, width: active ? 2 : 1),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(background ?? e.poster, alignment: Alignment.topCenter),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x33000000), Color(0xE6000000)],
                      stops: [0, 0.4, 1],
                    ),
                  ),
                ),
                if (left != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xB3000000), borderRadius: BorderRadius.circular(8)),
                      child: Text(left, style: t.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (e.season != null && e.episode != null)
                        Text(tr('T{s} · E{e}', {'s': e.season, 'e': e.episode}),
                            style: t.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                      Text(e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                      if (e.episodeTitle != null && e.episodeTitle!.isNotEmpty)
                        Text(e.episodeTitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(color: Colors.white70)),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: e.progress,
                          minHeight: 3,
                          backgroundColor: Colors.white24,
                          color: Colors.white,
                        ),
                      ),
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

/// "Faltam 1 h 2 min", or null when the duration is unknown.
String? timeLeftLabel(WatchProgress e) {
  if (e.durationMs <= 0) return null;
  final left = Duration(milliseconds: (e.durationMs - e.positionMs).clamp(0, e.durationMs));
  final h = left.inHours;
  final m = left.inMinutes.remainder(60);
  if (h > 0) return tr('Faltam {h} h {m} min', {'h': h, 'm': m.toString().padLeft(2, '0')});
  if (m > 0) return tr('Faltam {m} min', {'m': m});
  return tr('A terminar');
}
