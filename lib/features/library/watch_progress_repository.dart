import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/core/utils/ids.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';

import 'package:vinovim/features/library/watch_progress_models.dart';

final watchProgressProvider =
    AsyncNotifierProvider<WatchProgressController, List<WatchProgress>>(WatchProgressController.new);

/// Latest unfinished entry per title, newest first.
final continueWatchingProvider = Provider<List<WatchProgress>>((ref) {
  final entries = ref.watch(watchProgressProvider).value ?? const <WatchProgress>[];
  final seen = <String>{};
  final out = <WatchProgress>[];
  for (final e in entries) {
    if (!seen.add(e.contentId)) continue;
    if (e.resumable) out.add(e);
    if (out.length == 20) break;
  }
  return out;
});

/// Saved progress for a specific video, if any.
final progressProvider = Provider.family<WatchProgress?, ({String contentId, String videoId})>((ref, key) {
  final entries = ref.watch(watchProgressProvider).value ?? const <WatchProgress>[];
  for (final e in entries) {
    if (e.contentId == key.contentId && e.videoId == key.videoId) return e;
  }
  return null;
});

class WatchProgressController extends AsyncNotifier<List<WatchProgress>> {
  late String _profileId;

  SupabaseClient? get _client =>
      ref.read(currentUserIdProvider) == null ? null : ref.read(supabaseProvider);
  LocalStore get _store => ref.read(localStoreProvider);
  String get _localKey => 'history.$_profileId';

  @override
  Future<List<WatchProgress>> build() async {
    ref.watch(currentUserIdProvider);
    _profileId = (await ref.watch(activeProfileProvider.future)).id;
    final client = _client;
    if (client != null) {
      final rows = await client
          .from('watch_history')
          .select('content_id, content_type, video_id, season, episode, title, episode_title, '
              'poster_url, position_ms, duration_ms, completed, last_watched_at')
          .eq('profile_id', _profileId)
          .isFilter('deleted_at', null)
          .order('last_watched_at', ascending: false)
          .limit(300);
      return rows.map(WatchProgress.fromJson).toList();
    }
    return _store.readList(_localKey).map(WatchProgress.fromJson).toList()
      ..sort((a, b) => b.lastWatchedAt.compareTo(a.lastWatchedAt));
  }

  List<WatchProgress> get _current => state.value ?? const [];

  /// Saves progress (called periodically by the player).
  Future<void> record(WatchProgress entry) async {
    final list = [
      entry,
      ..._current.where((e) => !(e.contentId == entry.contentId && e.videoId == entry.videoId)),
    ];
    state = AsyncData(list);
    final client = _client;
    if (client != null) {
      await client.from('watch_history').upsert({
        ...entry.toJson(),
        'content_type': dbContentType(entry.type),
        'profile_id': _profileId,
        'deleted_at': null,
      }, onConflict: 'profile_id,content_id,video_id');
    } else {
      await _store.writeList(_localKey, list.take(300).map((e) => e.toJson()).toList());
    }
  }

  /// Removes every entry of a title from "Continuar a ver".
  Future<void> removeTitle(String contentId) async {
    final list = _current.where((e) => e.contentId != contentId).toList();
    state = AsyncData(list);
    final client = _client;
    if (client != null) {
      await client
          .from('watch_history')
          .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
          .eq('profile_id', _profileId)
          .eq('content_id', contentId);
    } else {
      await _store.writeList(_localKey, list.map((e) => e.toJson()).toList());
    }
  }

  Future<void> clear() async {
    state = const AsyncData([]);
    final client = _client;
    if (client != null) {
      await client
          .from('watch_history')
          .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
          .eq('profile_id', _profileId);
    } else {
      await _store.remove(_localKey);
    }
  }
}
