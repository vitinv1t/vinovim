import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/core/utils/ids.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';
import 'package:vinovim/engines/metadata_engine/catalog_models.dart';
import 'package:vinovim/features/profiles/profile_repository.dart';

import 'package:vinovim/features/library/library_models.dart';

final libraryProvider =
    AsyncNotifierProvider<LibraryController, List<LibraryItem>>(LibraryController.new);

/// Whether a title is in the active profile's list.
final isInLibraryProvider = Provider.family<bool, String>((ref, contentId) {
  final items = ref.watch(libraryProvider).value ?? const <LibraryItem>[];
  return items.any((i) => i.contentId == contentId);
});

class LibraryController extends AsyncNotifier<List<LibraryItem>> {
  late String _profileId;

  SupabaseClient? get _client =>
      ref.read(currentUserIdProvider) == null ? null : ref.read(supabaseProvider);
  LocalStore get _store => ref.read(localStoreProvider);
  String get _localKey => 'library.$_profileId';

  @override
  Future<List<LibraryItem>> build() async {
    ref.watch(currentUserIdProvider);
    _profileId = (await ref.watch(activeProfileProvider.future)).id;
    final client = _client;
    if (client != null) {
      final rows = await client
          .from('library_items')
          .select('content_id, content_type, title, poster_url, background_url, release_info, added_at')
          .eq('profile_id', _profileId)
          .isFilter('deleted_at', null)
          .order('added_at', ascending: false);
      return rows.map(LibraryItem.fromJson).toList();
    }
    final items = _store.readList(_localKey).map(LibraryItem.fromJson).toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return items;
  }

  List<LibraryItem> get _current => state.value ?? const [];

  Future<void> add(MetaPreview meta) async {
    final item = LibraryItem.fromMeta(meta);
    final list = [item, ..._current.where((i) => i.contentId != meta.id)];
    final client = _client;
    if (client != null) {
      await client.from('library_items').upsert({
        ...item.toJson(),
        'content_type': dbContentType(item.type),
        'profile_id': _profileId,
        'deleted_at': null,
      }, onConflict: 'profile_id,content_id');
    } else {
      await _store.writeList(_localKey, list.map((i) => i.toJson()).toList());
    }
    state = AsyncData(list);
  }

  Future<void> remove(String contentId) async {
    final list = _current.where((i) => i.contentId != contentId).toList();
    final client = _client;
    if (client != null) {
      await client
          .from('library_items')
          .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
          .eq('profile_id', _profileId)
          .eq('content_id', contentId);
    } else {
      await _store.writeList(_localKey, list.map((i) => i.toJson()).toList());
    }
    state = AsyncData(list);
  }

  Future<void> toggle(MetaPreview meta) =>
      _current.any((i) => i.contentId == meta.id) ? remove(meta.id) : add(meta);
}
