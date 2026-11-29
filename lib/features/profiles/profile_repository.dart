import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/core/utils/ids.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';

import 'package:vinovim/features/profiles/profile_models.dart';
import 'package:vinovim/core/i18n/i18n.dart';

final profilesProvider =
    AsyncNotifierProvider<ProfilesController, List<Profile>>(ProfilesController.new);

/// Id of the profile in use, remembered per account on this device.
final activeProfileIdProvider =
    NotifierProvider<ActiveProfileController, String?>(ActiveProfileController.new);

/// The profile in use (falls back to the default, then the first one).
final activeProfileProvider = FutureProvider<Profile>((ref) async {
  final profiles = await ref.watch(profilesProvider.future);
  final activeId = ref.watch(activeProfileIdProvider);
  for (final p in profiles) {
    if (p.id == activeId) return p;
  }
  return profiles.firstWhere((p) => p.isDefault, orElse: () => profiles.first);
});

class ActiveProfileController extends Notifier<String?> {
  String get _key => 'profile.active.${ref.read(storageScopeProvider)}';

  @override
  String? build() {
    final scope = ref.watch(storageScopeProvider);
    return ref.read(localStoreProvider).getString('profile.active.$scope');
  }

  Future<void> select(String profileId) async {
    state = profileId;
    await ref.read(localStoreProvider).setString(_key, profileId);
  }
}

class ProfilesController extends AsyncNotifier<List<Profile>> {
  SupabaseClient? get _client =>
      ref.read(currentUserIdProvider) == null ? null : ref.read(supabaseProvider);
  LocalStore get _store => ref.read(localStoreProvider);
  static const _localKey = 'profiles.local';

  @override
  Future<List<Profile>> build() async {
    ref.watch(currentUserIdProvider);
    final client = _client;
    if (client != null) {
      final rows = await client
          .from('profiles')
          .select('id, name, avatar, is_kids, is_default')
          .isFilter('deleted_at', null)
          .order('created_at', ascending: true);
      final list = rows.map(Profile.fromJson).toList();
      // The sign-up trigger creates the default profile; recreate it if an
      // account ever ends up with none.
      if (list.isEmpty) list.add(await _insertRemote(client, 'Perfil', '0', false, isDefault: true));
      return list;
    }
    final local = _store.readList(_localKey).map(Profile.fromJson).toList();
    if (local.isEmpty) {
      local.add(Profile(id: newUuid(), name: 'Eu', isDefault: true));
      await _saveLocal(local);
    }
    return local;
  }

  List<Profile> get _current => state.value ?? const [];

  Future<void> _saveLocal(List<Profile> list) =>
      _store.writeList(_localKey, list.map((p) => p.toJson()).toList());

  Future<Profile> _insertRemote(SupabaseClient client, String name, String avatar, bool kids,
      {bool isDefault = false}) async {
    final row = await client
        .from('profiles')
        .insert({'name': name, 'avatar': avatar, 'is_kids': kids, 'is_default': isDefault})
        .select('id, name, avatar, is_kids, is_default')
        .single();
    return Profile.fromJson(row);
  }

  static String _cleanName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ProfileException(tr('Escreve um nome para o perfil.'));
    if (trimmed.length > 32) throw ProfileException(tr('O nome pode ter no máximo 32 caracteres.'));
    return trimmed;
  }

  Future<Profile> create({required String name, String avatar = '0', bool isKids = false}) async {
    if (_current.length >= maxProfiles) {
      throw ProfileException(tr('Podes ter no máximo {n} perfis.', {'n': maxProfiles}));
    }
    final clean = _cleanName(name);
    final client = _client;
    final Profile profile;
    if (client != null) {
      try {
        profile = await _insertRemote(client, clean, avatar, isKids);
      } on PostgrestException catch (e) {
        if (e.message.contains('profile_limit_reached')) {
          throw ProfileException(tr('Podes ter no máximo {n} perfis.', {'n': maxProfiles}));
        }
        rethrow;
      }
    } else {
      profile = Profile(id: newUuid(), name: clean, avatar: avatar, isKids: isKids);
      await _saveLocal([..._current, profile]);
    }
    state = AsyncData([..._current, profile]);
    return profile;
  }

  Future<void> edit(Profile profile, {String? name, String? avatar, bool? isKids}) async {
    final updated = profile.copyWith(
      name: name == null ? null : _cleanName(name),
      avatar: avatar,
      isKids: isKids,
    );
    final list = [for (final p in _current) p.id == profile.id ? updated : p];
    final client = _client;
    if (client != null) {
      await client
          .from('profiles')
          .update({'name': updated.name, 'avatar': updated.avatar, 'is_kids': updated.isKids})
          .eq('id', profile.id);
    } else {
      await _saveLocal(list);
    }
    state = AsyncData(list);
  }

  Future<void> delete(Profile profile) async {
    if (profile.isDefault) {
      throw ProfileException(tr('O perfil principal não pode ser apagado.'));
    }
    final list = _current.where((p) => p.id != profile.id).toList();
    final client = _client;
    if (client != null) {
      await client
          .from('profiles')
          .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', profile.id);
    } else {
      await _saveLocal(list);
    }
    if (ref.read(activeProfileIdProvider) == profile.id) {
      final fallback = list.firstWhere((p) => p.isDefault, orElse: () => list.first);
      await ref.read(activeProfileIdProvider.notifier).select(fallback.id);
    }
    state = AsyncData(list);
  }
}
