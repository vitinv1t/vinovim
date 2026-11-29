import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/core/config/env.dart';

/// Set to true in `main()` once `Supabase.initialize` succeeded.
bool supabaseReady = false;

/// The Supabase client, or null when the build has no backend configured
/// (the app then runs fully local).
final supabaseProvider = Provider<SupabaseClient?>(
  (ref) => Env.hasBackend && supabaseReady ? Supabase.instance.client : null,
);

/// The signed-in user, updated on every auth change.
final authUserProvider = StreamProvider<User?>((ref) async* {
  final client = ref.watch(supabaseProvider);
  if (client == null) {
    yield null;
    return;
  }
  yield client.auth.currentUser;
  yield* client.auth.onAuthStateChange.map((state) => state.session?.user);
});

/// Id of the signed-in user, or null in local mode. Reads the current session
/// synchronously so data providers never flash local data for a signed-in
/// user while the auth stream starts.
final currentUserIdProvider = Provider<String?>((ref) {
  final async = ref.watch(authUserProvider);
  if (async.hasValue) return async.value?.id;
  return ref.watch(supabaseProvider)?.auth.currentUser?.id;
});

/// Key used to scope local data: the user id or `local`.
final storageScopeProvider =
    Provider<String>((ref) => ref.watch(currentUserIdProvider) ?? 'local');

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
