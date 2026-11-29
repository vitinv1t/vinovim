/// Tolerant JSON readers. Addon responses come from third parties, so every
/// field is read defensively instead of being cast blindly.
typedef JsonMap = Map<String, dynamic>;

String? jsonString(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (value is num) return value.toString();
  return null;
}

int? jsonInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

bool jsonBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

JsonMap? jsonMap(Object? value) {
  if (value is Map<Object?, Object?>) {
    return value.map((key, v) => MapEntry(key.toString(), v));
  }
  return null;
}

List<Object?> jsonList(Object? value) => value is List<Object?> ? value : const [];

List<String> jsonStrings(Object? value) =>
    jsonList(value).map(jsonString).whereType<String>().toList(growable: false);

List<JsonMap> jsonMaps(Object? value) =>
    jsonList(value).map(jsonMap).whereType<JsonMap>().toList(growable: false);

DateTime? jsonDate(Object? value) {
  final text = jsonString(value);
  return text == null ? null : DateTime.tryParse(text);
}
