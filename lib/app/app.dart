import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_theme.dart';
import 'package:vinovim/core/navigation/app_router.dart';

class VinovimApp extends ConsumerWidget {
  const VinovimApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'VINOVIM',
        debugShowCheckedModeBanner: false,
        theme: VvTheme.dark(),
        darkTheme: VvTheme.dark(),
        themeMode: ThemeMode.dark,
        routerConfig: ref.watch(appRouterProvider),
      );
}
