import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';
import 'package:vinovim/features/profiles/profiles_screen.dart';

/// Main tabs, in the order of the shell branches.
const List<({String label, IconData icon, IconData selectedIcon})> appTabs = [
  (label: 'Início', icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
  (label: 'Explorar', icon: Icons.explore_outlined, selectedIcon: Icons.explore_rounded),
  (label: 'Pesquisar', icon: Icons.search_rounded, selectedIcon: Icons.manage_search_rounded),
  (label: 'Biblioteca', icon: Icons.video_library_outlined, selectedIcon: Icons.video_library_rounded),
  (label: 'Definições', icon: Icons.settings_outlined, selectedIcon: Icons.settings_rounded),
];

/// Hosts the tabs: a side rail on wide windows, a bottom bar on phones.
class RootTabHost extends ConsumerWidget {
  const RootTabHost({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _go(int index) => shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!VvLayout.isWide(context)) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _go,
          destinations: [
            for (final t in appTabs)
              NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label),
          ],
        ),
      );
    }
    final profile = ref.watch(activeProfileProvider).value;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _go,
            labelType: NavigationRailLabelType.all,
            minWidth: 88,
            groupAlignment: -0.6,
            leading: Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 12),
              child: Image.asset(VvAssets.symbol, width: 44),
            ),
            trailing: profile == null
                ? null
                : Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 22),
                        child: Tooltip(
                          message: 'Perfil: ${profile.name}',
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => context.push('/profiles'),
                            child: ProfileAvatar(profile: profile, size: 40),
                          ),
                        ),
                      ),
                    ),
                  ),
            destinations: [
              for (final t in appTabs)
                NavigationRailDestination(
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.selectedIcon),
                  label: Text(t.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1, color: VvColors.stroke),
          Expanded(child: shell),
        ],
      ),
    );
  }
}
