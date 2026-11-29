import 'package:vinovim/core/utils/json.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// An extra parameter a catalog accepts (`search`, `genre`, `skip`, …).
class CatalogExtra {
  const CatalogExtra({required this.name, this.isRequired = false, this.options = const []});

  final String name;
  final bool isRequired;
  final List<String> options;
}

/// A catalog published by an addon.
class ManifestCatalog {
  const ManifestCatalog({
    required this.type,
    required this.id,
    required this.name,
    this.extra = const [],
  });

  factory ManifestCatalog.fromJson(JsonMap json) {
    final extras = <CatalogExtra>[
      for (final e in jsonMaps(json['extra']))
        if (jsonString(e['name']) != null)
          CatalogExtra(
            name: jsonString(e['name'])!,
            isRequired: jsonBool(e['isRequired']),
            options: jsonStrings(e['options']),
          ),
    ];
    // Legacy manifests list the extras as plain names.
    if (extras.isEmpty) {
      final required = jsonStrings(json['extraRequired']).toSet();
      for (final name in {...jsonStrings(json['extraSupported']), ...required}) {
        extras.add(CatalogExtra(name: name, isRequired: required.contains(name)));
      }
    }
    final type = jsonString(json['type']) ?? 'other';
    final id = jsonString(json['id']) ?? '';
    return ManifestCatalog(
      type: type,
      id: id,
      name: jsonString(json['name']) ?? id,
      extra: extras,
    );
  }

  final String type;
  final String id;
  final String name;
  final List<CatalogExtra> extra;

  bool get supportsSearch => extra.any((e) => e.name == 'search');

  /// Whether the catalog can be listed with no user input (genre is optional
  /// unless required; search-only catalogs are excluded).
  bool get isBrowsable =>
      !extra.any((e) => e.isRequired && e.name != 'skip' && e.name != 'genre') &&
      !extra.any((e) => e.isRequired && e.name == 'genre' && e.options.isEmpty);

  bool get requiresGenre => extra.any((e) => e.name == 'genre' && e.isRequired);

  List<String> get genres =>
      extra.where((e) => e.name == 'genre').expand((e) => e.options).toList(growable: false);
}

/// A resource entry (`catalog`, `meta`, `stream`, `subtitles`).
class ManifestResource {
  const ManifestResource({required this.name, this.types, this.idPrefixes});

  final String name;
  final List<String>? types;
  final List<String>? idPrefixes;
}

/// Addon manifest (`manifest.json`).
class AddonManifest {
  const AddonManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.raw,
    this.description,
    this.logo,
    this.background,
    this.types = const [],
    this.catalogs = const [],
    this.resources = const [],
    this.idPrefixes,
  });

  factory AddonManifest.fromJson(JsonMap json) {
    final id = jsonString(json['id']);
    final name = jsonString(json['name']);
    if (id == null || name == null) {
      throw FormatException(tr('Manifest inválido: faltam "id" ou "name".'));
    }
    final resources = <ManifestResource>[];
    for (final entry in jsonList(json['resources'])) {
      final asName = jsonString(entry);
      if (asName != null) {
        resources.add(ManifestResource(name: asName));
        continue;
      }
      final map = jsonMap(entry);
      final resName = map == null ? null : jsonString(map['name']);
      if (map != null && resName != null) {
        resources.add(ManifestResource(
          name: resName,
          types: map.containsKey('types') ? jsonStrings(map['types']) : null,
          idPrefixes: map.containsKey('idPrefixes') ? jsonStrings(map['idPrefixes']) : null,
        ));
      }
    }
    return AddonManifest(
      id: id,
      name: name,
      version: jsonString(json['version']) ?? '0.0.0',
      description: jsonString(json['description']),
      logo: jsonString(json['logo']),
      background: jsonString(json['background']),
      types: jsonStrings(json['types']),
      catalogs: jsonMaps(json['catalogs']).map(ManifestCatalog.fromJson).toList(growable: false),
      resources: resources,
      idPrefixes: json.containsKey('idPrefixes') ? jsonStrings(json['idPrefixes']) : null,
      raw: json,
    );
  }

  final String id;
  final String name;
  final String version;
  final String? description;
  final String? logo;
  final String? background;
  final List<String> types;
  final List<ManifestCatalog> catalogs;
  final List<ManifestResource> resources;
  final List<String>? idPrefixes;

  /// The original JSON, stored as-is so nothing is lost on sync.
  final JsonMap raw;

  bool hasResource(String name) => resources.any((r) => r.name == name);

  /// Whether this addon can answer [resource] for an item of [type] / [id].
  bool supports(String resource, String type, String id) {
    for (final r in resources) {
      if (r.name != resource) continue;
      final types = r.types ?? this.types;
      if (types.isNotEmpty && !types.contains(type)) continue;
      final prefixes = r.idPrefixes ?? idPrefixes;
      if (prefixes != null && prefixes.isNotEmpty && !prefixes.any(id.startsWith)) continue;
      return true;
    }
    return false;
  }
}

/// An addon installed on this profile/account.
class InstalledAddon {
  const InstalledAddon({
    required this.transportUrl,
    required this.manifest,
    this.enabled = true,
    this.position = 0,
  });

  factory InstalledAddon.fromJson(JsonMap json) => InstalledAddon(
        transportUrl: jsonString(json['transport_url']) ?? '',
        manifest: AddonManifest.fromJson(jsonMap(json['manifest']) ?? const {}),
        enabled: jsonBool(json['enabled'], fallback: true),
        position: jsonInt(json['position']) ?? 0,
      );

  /// URL of `manifest.json`.
  final String transportUrl;
  final AddonManifest manifest;
  final bool enabled;
  final int position;

  /// Base URL every resource path is appended to.
  String get baseUrl {
    final url = transportUrl.endsWith('/manifest.json')
        ? transportUrl.substring(0, transportUrl.length - '/manifest.json'.length)
        : transportUrl;
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  InstalledAddon copyWith({bool? enabled, int? position, AddonManifest? manifest}) => InstalledAddon(
        transportUrl: transportUrl,
        manifest: manifest ?? this.manifest,
        enabled: enabled ?? this.enabled,
        position: position ?? this.position,
      );

  JsonMap toJson() => {
        'transport_url': transportUrl,
        'manifest': manifest.raw,
        'enabled': enabled,
        'position': position,
      };
}
