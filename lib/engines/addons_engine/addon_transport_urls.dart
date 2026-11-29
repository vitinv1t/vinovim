/// Addon transport URLs: manifest location and resource paths.
abstract final class AddonTransportUrls {
  /// Accepts URLs with or without the scheme and `/manifest.json`.
  static String normalizeManifest(String input) {
    var url = input.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (!url.endsWith('/manifest.json')) url = '$url/manifest.json';
    return url;
  }

  /// `{base}/{resource}/{type}/{id}[/{extra}].json`
  static Uri resource(
    String baseUrl,
    String resource,
    String type,
    String id, {
    Map<String, String> extra = const {},
  }) {
    String enc(String v) => Uri.encodeComponent(v).replaceAll('%3A', ':');
    final extraPart = extra.isEmpty
        ? ''
        : '/${extra.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}';
    return Uri.parse('$baseUrl/$resource/${enc(type)}/${enc(id)}$extraPart.json');
  }
}
