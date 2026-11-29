import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';
import 'package:vinovim/features/authentication/auth_screen.dart';

final appGateProvider = Provider<AppGate>((ref) {
  final gate = AppGate(ref.watch(supabaseProvider), ref.watch(localStoreProvider));
  ref.onDispose(gate.dispose);
  return gate;
});

/// Decides where the app may go: on a build with accounts, the first launch
/// shows the sign-in screen until the user signs in or chooses to continue
/// without an account.
class AppGate extends ChangeNotifier {
  AppGate(this._client, this._store) {
    final client = _client;
    if (client != null) {
      _sub = client.auth.onAuthStateChange.listen((_) => notifyListeners());
    }
  }

  final SupabaseClient? _client;
  final LocalStore _store;
  StreamSubscription<AuthState>? _sub;

  bool get _signedIn => _client?.auth.currentUser != null;
  bool get _skipped => _store.getBool(authSkippedKey) ?? false;

  String? redirect(String location) {
    if (_client == null) return location == '/auth' ? '/home' : null;
    if (!_signedIn && !_skipped && location != '/auth') return '/auth';
    return null;
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
