import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/app/app_gate.dart';
import 'package:vinovim/features/addons/addons_screen.dart';
import 'package:vinovim/features/authentication/auth_screen.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/features/discover/discover_screen.dart';
import 'package:vinovim/features/details/meta_details_screen.dart';
import 'package:vinovim/features/home/home_screen.dart';
import 'package:vinovim/features/library/library_screen.dart';
import 'package:vinovim/engines/media_engine/player_models.dart';
import 'package:vinovim/features/player/player_screen.dart';
import 'package:vinovim/features/profiles/profiles_screen.dart';
import 'package:vinovim/features/discover/search_screen.dart';
import 'package:vinovim/features/settings/settings_screen.dart';
import 'package:vinovim/app/root_tab_host.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final gate = ref.watch(appGateProvider);
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/home',
    refreshListenable: gate,
    redirect: (context, state) => gate.redirect(state.matchedLocation),
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => RootTabHost(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/discover',
              builder: (_, state) => DiscoverScreen(initialKey: state.uri.queryParameters['key']),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/library', builder: (_, _) => const LibraryScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/details/:type/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => MetaDetailsScreen(
          type: state.pathParameters['type']!,
          id: state.pathParameters['id']!,
          preview: state.extra is MetaPreview ? state.extra! as MetaPreview : null,
        ),
      ),
      GoRoute(
        path: '/player',
        parentNavigatorKey: _rootKey,
        redirect: (_, state) => state.extra is PlayerArgs ? null : '/home',
        builder: (_, state) => PlayerScreen(args: state.extra! as PlayerArgs),
      ),
      GoRoute(path: '/addons', parentNavigatorKey: _rootKey, builder: (_, _) => const AddonsScreen()),
      GoRoute(path: '/profiles', parentNavigatorKey: _rootKey, builder: (_, _) => const ProfilesScreen()),
      GoRoute(path: '/auth', parentNavigatorKey: _rootKey, builder: (_, _) => const AuthScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
