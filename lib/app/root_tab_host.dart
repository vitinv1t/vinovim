import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/i18n/i18n.dart';
import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/profiles/profile_models.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';
import 'package:vinovim/features/profiles/profiles_screen.dart';

/// Shell branches, in order.
abstract final class AppTab {
  static const int home = 0;
  static const int discover = 1;
  static const int search = 2;
  static const int library = 3;
  static const int settings = 4;
}

typedef _TabSpec = ({int branch, String label, IconData icon, IconData selectedIcon});

/// Navigation tabs, the same on every screen size. Descobrir is reached from
/// Pesquisar and Definições from Perfil.
List<_TabSpec> get _barTabs => [
      (branch: AppTab.home, label: tr('Início'), icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
      (branch: AppTab.search, label: tr('Pesquisar'), icon: Icons.search_rounded, selectedIcon: Icons.search_rounded),
      (
        branch: AppTab.library,
        label: tr('Biblioteca'),
        icon: Icons.video_library_outlined,
        selectedIcon: Icons.video_library_rounded,
      ),
      (branch: AppTab.settings, label: tr('Perfil'), icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded),
    ];

/// Hosts the sections under a floating bar: at the top of wide windows, at
/// the bottom on phones.
///
/// On launch, when the account has more than one profile, it opens the
/// profile selector once.
class RootTabHost extends ConsumerStatefulWidget {
  const RootTabHost({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<RootTabHost> createState() => _RootTabHostState();
}

class _RootTabHostState extends ConsumerState<RootTabHost> {
  late final ProviderSubscription<AsyncValue<List<Profile>>> _profilesSub;
  bool _askedProfile = false;

  StatefulNavigationShell get shell => widget.shell;

  @override
  void initState() {
    super.initState();
    _profilesSub = ref.listenManual(profilesProvider, (_, next) {
      final list = next.value;
      if (_askedProfile || list == null) return;
      _askedProfile = true;
      if (list.length < 2) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(context.push('/profiles'));
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _profilesSub.close();
    super.dispose();
  }

  void _go(int branch) => shell.goBranch(branch, initialLocation: branch == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(activeProfileProvider).value;
    // Descobrir is reached from Pesquisar.
    final current = shell.currentIndex == AppTab.discover ? AppTab.search : shell.currentIndex;
    if (!VvLayout.isWide(context)) {
      return Scaffold(
        extendBody: true,
        body: shell,
        bottomNavigationBar: _FloatingBar(current: current, profile: profile, onSelect: _go),
      );
    }
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: shell),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: FocusTraversalGroup(
                    child: _FloatingBar(current: current, profile: profile, onSelect: _go, top: true),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating, rounded navigation. Solid (no blur) to keep scrolling cheap on
/// the GPU.
class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.current, required this.profile, required this.onSelect, this.top = false});

  final int current;
  final Profile? profile;
  final ValueChanged<int> onSelect;

  /// Placed at the top of the window (wide layouts).
  final bool top;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: top ? const EdgeInsets.fromLTRB(16, 16, 16, 0) : EdgeInsets.fromLTRB(16, 0, 16, bottom + 12),
      child: Container(
        height: 68,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xF2141019),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: VvColors.strokeStrong),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 8))],
        ),
        child: Row(
          children: [
            for (final t in _barTabs)
              Expanded(
                child: _BarItem(
                  spec: t,
                  selected: t.branch == current,
                  profile: t.branch == AppTab.settings ? profile : null,
                  onTap: () => onSelect(t.branch),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.spec, required this.selected, required this.onTap, this.profile});

  final _TabSpec spec;
  final bool selected;
  final Profile? profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? VvColors.text : VvColors.textMuted;
    final p = profile;
    return Semantics(
      button: true,
      selected: selected,
      label: spec.label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: selected ? const Color(0x1FFFFFFF) : Colors.transparent,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (p != null)
                  ProfileAvatar(profile: p, size: 24, selected: selected)
                else
                  Icon(selected ? spec.selectedIcon : spec.icon, size: 24, color: color),
                const SizedBox(height: 3),
                Text(
                  spec.label,
                  maxLines: 1,
                  style: TextStyle(fontSize: 11.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
