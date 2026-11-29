import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';

import 'package:vinovim/engines/addons_engine/addon_http_client.dart';
import 'package:vinovim/engines/addons_engine/addon_models.dart';
import 'package:vinovim/engines/addons_engine/addon_transport_urls.dart';

final addonRepositoryProvider = Provider<AddonRepository>((ref) {
  final client = ref.watch(supabaseProvider);
  final userId = ref.watch(currentUserIdProvider);
  final local = LocalAddonRepository(ref.watch(localStoreProvider));
  if (client != null && userId != null) return RemoteAddonRepository(client, local);
  return local;
});

/// Installed addons, stored per account (cloud) or on this device (local).
abstract interface class AddonRepository {
  /// Whether the default addons were already offered to this account.
  bool get seeded;
  Future<void> markSeeded();
  Future<List<InstalledAddon>> load();
  Future<void> save(InstalledAddon addon);
  Future<void> remove(String transportUrl);
  Future<void> saveOrder(List<InstalledAddon> addons);
}

class LocalAddonRepository implements AddonRepository {
  LocalAddonRepository(this._store, {this.scope = 'local'});

  final LocalStore _store;
  final String scope;

  String get _key => 'addons.$scope';

  @override
  bool get seeded => _store.getBool('$_key.seeded') ?? false;

  @override
  Future<void> markSeeded() => _store.setBool('$_key.seeded', true);

  @override
  Future<List<InstalledAddon>> load() async {
    final out = <InstalledAddon>[];
    for (final json in _store.readList(_key)) {
      try {
        out.add(InstalledAddon.fromJson(json));
      } on FormatException {
        // Skip a corrupted entry instead of losing every addon.
      }
    }
    out.sort((a, b) => a.position.compareTo(b.position));
    return out;
  }

  Future<void> _write(List<InstalledAddon> addons) =>
      _store.writeList(_key, addons.map((a) => a.toJson()).toList());

  @override
  Future<void> save(InstalledAddon addon) async {
    final list = await load();
    final i = list.indexWhere((a) => a.transportUrl == addon.transportUrl);
    if (i >= 0) {
      list[i] = addon;
    } else {
      list.add(addon);
    }
    await _write(list);
  }

  @override
  Future<void> remove(String transportUrl) async {
    final list = await load();
    list.removeWhere((a) => a.transportUrl == transportUrl);
    await _write(list);
  }

  @override
  Future<void> saveOrder(List<InstalledAddon> addons) => _write(addons);
}

/// Cloud storage in `user_addons` (RLS restricts rows to the signed-in user).
class RemoteAddonRepository implements AddonRepository {
  RemoteAddonRepository(this._client, this._local);

  final SupabaseClient _client;
  final LocalAddonRepository _local;

  String get _uid => _client.auth.currentUser!.id;

  @override
  bool get seeded => _local._store.getBool('addons.$_uid.seeded') ?? false;

  @override
  Future<void> markSeeded() => _local._store.setBool('addons.$_uid.seeded', true);

  @override
  Future<List<InstalledAddon>> load() async {
    final rows = await _client
        .from('user_addons')
        .select('transport_url, manifest, enabled, position')
        .isFilter('deleted_at', null)
        .order('position', ascending: true);
    final out = <InstalledAddon>[];
    for (final row in rows) {
      try {
        out.add(InstalledAddon.fromJson(row));
      } on FormatException {
        // Ignore rows with a manifest this version cannot read.
      }
    }
    // A cloud account with no addons yet adopts the ones used on this device.
    if (out.isEmpty && !seeded) {
      final localAddons = await _local.load();
      for (final addon in localAddons) {
        await save(addon);
      }
      return localAddons;
    }
    return out;
  }

  @override
  Future<void> save(InstalledAddon addon) async {
    final JsonMap row = {
      'transport_url': addon.transportUrl,
      'addon_id': addon.manifest.id,
      'manifest': addon.manifest.raw,
      'enabled': addon.enabled,
      'position': addon.position,
      'last_status': 'ok',
      'last_checked_at': DateTime.now().toUtc().toIso8601String(),
      'deleted_at': null,
    };
    await _client.from('user_addons').upsert(row, onConflict: 'user_id,transport_url');
  }

  @override
  Future<void> remove(String transportUrl) async {
    await _client
        .from('user_addons')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('transport_url', transportUrl);
  }

  @override
  Future<void> saveOrder(List<InstalledAddon> addons) async {
    for (final addon in addons) {
      await _client
          .from('user_addons')
          .update({'position': addon.position})
          .eq('transport_url', addon.transportUrl);
    }
  }
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

final addonsProvider =
    AsyncNotifierProvider<AddonsController, List<InstalledAddon>>(AddonsController.new);

/// Enabled addons in the user's order.
final enabledAddonsProvider = FutureProvider<List<InstalledAddon>>((ref) async {
  final all = await ref.watch(addonsProvider.future);
  return all.where((a) => a.enabled).toList(growable: false);
});

class AddonsController extends AsyncNotifier<List<InstalledAddon>> {
  AddonRepository get _repo => ref.read(addonRepositoryProvider);
  AddonHttpClient get _client => ref.read(addonHttpClientProvider);

  @override
  Future<List<InstalledAddon>> build() async {
    final repo = ref.watch(addonRepositoryProvider);
    final list = await repo.load();
    if (!repo.seeded) await repo.markSeeded();
    return list;
  }

  List<InstalledAddon> get _current => state.value ?? const [];

  /// Fetches the manifest at [input] and installs (or updates) the addon.
  Future<InstalledAddon> install(String input) async {
    final url = AddonTransportUrls.normalizeManifest(input);
    final manifest = await _client.fetchManifest(url);
    final list = [..._current];
    final i = list.indexWhere((a) => a.transportUrl == url);
    final addon = i >= 0
        ? list[i].copyWith(manifest: manifest)
        : InstalledAddon(transportUrl: url, manifest: manifest, position: list.length);
    if (i >= 0) {
      list[i] = addon;
    } else {
      list.add(addon);
    }
    await _repo.save(addon);
    state = AsyncData(list);
    return addon;
  }

  Future<void> remove(InstalledAddon addon) async {
    await _repo.remove(addon.transportUrl);
    final list = _current.where((a) => a.transportUrl != addon.transportUrl).toList();
    state = AsyncData(_renumber(list));
    await _repo.saveOrder(state.value ?? const []);
  }

  Future<void> setEnabled(InstalledAddon addon, bool enabled) async {
    final updated = addon.copyWith(enabled: enabled);
    await _repo.save(updated);
    state = AsyncData([
      for (final a in _current) a.transportUrl == addon.transportUrl ? updated : a,
    ]);
  }

  /// Moves the addon at [oldIndex] to [newIndex] (already adjusted for the removal).
  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = [..._current];
    if (oldIndex < 0 || oldIndex >= list.length) return;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), item);
    final renumbered = _renumber(list);
    state = AsyncData(renumbered);
    await _repo.saveOrder(renumbered);
  }

  /// Re-downloads every manifest (catalogs and resources may change).
  Future<int> refreshManifests() async {
    var failed = 0;
    final list = <InstalledAddon>[];
    for (final addon in _current) {
      try {
        final manifest = await _client.fetchManifest(addon.transportUrl);
        final updated = addon.copyWith(manifest: manifest);
        await _repo.save(updated);
        list.add(updated);
      } on Exception {
        failed++;
        list.add(addon);
      }
    }
    state = AsyncData(list);
    return failed;
  }

  static List<InstalledAddon> _renumber(List<InstalledAddon> list) => [
        for (var i = 0; i < list.length; i++) list[i].copyWith(position: i),
      ];
}
