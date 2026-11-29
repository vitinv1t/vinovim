import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

/// Desktop side navigation: every section.
const List<_TabSpec> _railTabs = [
  (branch: AppTab.home, label: 'Início', icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
  (branch: AppTab.discover, label: 'Descobrir', icon: Icons.explore_outlined, selectedIcon: Icons.explore_rounded),
  (branch: AppTab.search, label: 'Pesquisar', icon: Icons.search_rounded, selectedIcon: Icons.search_rounded),
  (branch: AppTab.library, label: 'Biblioteca', icon: Icons.video_library_outlined, selectedIcon: Icons.video_library_rounded),
  (branch: AppTab.settings, label: 'Definições', icon: Icons.settings_outlined, selectedIcon: Icons.settings_rounded),
];

/// Phone bar: Descobrir lives inside Pesquisar, Definições inside Perfil.
const List<_TabSpec> _barTabs = [
  (branch: AppTab.home, label: 'Início', icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
  (branch: AppTab.search, label: 'Pesquisar', icon: Icons.search_rounded, selectedIcon: Icons.search_rounded),
  (branch: AppTab.library, label: 'Biblioteca', icon: Icons.video_library_outlined, selectedIcon: Icons.video_library_rounded),
  (branch: AppTab.settings, label: 'Perfil', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded),
];

/// Hosts the sections: a side rail on wide windows, a floating bar on phones.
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
    if (!VvLayout.isWide(context)) {
      // Descobrir is reached from Pesquisar on phones.
      final current = shell.currentIndex == AppTab.discover ? AppTab.search : shell.currentIndex;
      return Scaffold(
        extendBody: true,
        body: shell,
        bottomNavigationBar: _FloatingBar(current: current, profile: profile, onSelect: _go),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          _SideRail(current: shell.currentIndex, profile: profile, onSelect: _go),
          Expanded(child: shell),
        ],
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.current, required this.profile, required this.onSelect});

  final int current;
  final Profile? profile;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return SizedBox(
      width: VvLayout.railWidth,
      child: Column(
        children: [
          const SizedBox(height: 28),
          Semantics(label: 'VINOVIM', child: Image.asset(VvAssets.symbol, width: 40)),
          Expanded(
            child: Center(
              child: FocusTraversalGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final t in _railTabs)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: _RailButton(
                          spec: t,
                          selected: t.branch == current,
                          onTap: () => onSelect(t.branch),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (p != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 26),
              child: Tooltip(
                message: 'Perfil: ${p.name}',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.push('/profiles'),
                  child: ProfileAvatar(profile: p, size: 40),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RailButton extends StatefulWidget {
  const _RailButton({required this.spec, required this.selected, required this.onTap});

  final _TabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_RailButton> createState() => _RailButtonState();
}

class _RailButtonState extends State<_RailButton> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final icon = Icon(
      selected ? widget.spec.selectedIcon : widget.spec.icon,
      size: 28,
      color: selected ? Colors.white : (_hover || _focus ? VvColors.text : VvColors.textFaint),
    );
    return Tooltip(
      message: widget.spec.label,
      preferBelow: false,
      verticalOffset: 0,
      margin: const EdgeInsets.only(left: VvLayout.railWidth),
      waitDuration: const Duration(milliseconds: 400),
      child: Semantics(
        button: true,
        selected: selected,
        label: widget.spec.label,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap())},
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _hover || _focus ? VvColors.surfaceHigh : Colors.transparent,
                border: Border.all(color: _focus ? VvColors.pink : Colors.transparent, width: 2),
              ),
              alignment: Alignment.center,
              child: selected
                  ? ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (rect) => VvColors.brand.createShader(rect),
                      child: icon,
                    )
                  : icon,
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating, rounded phone navigation. Solid (no blur) to keep scrolling
/// cheap on the GPU.
class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.current, required this.profile, required this.onSelect});

  final int current;
  final Profile? profile;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 12),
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
