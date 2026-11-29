import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/app.dart';
import 'package:vinovim/core/config/env.dart';
import 'package:vinovim/core/data/backend.dart';
import 'package:vinovim/core/storage/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  if (Env.hasBackend) {
    try {
      await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabasePublishableKey);
      supabaseReady = true;
    } on Exception catch (e) {
      // Without the backend the app still works fully on this device.
      debugPrint('Supabase indisponível: $e');
    }
  }
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const VinovimApp(),
    ),
  );
}
