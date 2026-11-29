import 'package:flutter_test/flutter_test.dart';

import 'package:vinovim/engines/addons_engine/addon_models.dart';
import 'package:vinovim/engines/addons_engine/addon_transport_urls.dart';
import 'package:vinovim/engines/metadata_engine/meta_details_models.dart';
import 'package:vinovim/engines/addons_engine/stream_models.dart';

void main() {
  group('AddonTransportUrls', () {
    test('normalizes manifest URLs', () {
      expect(AddonTransportUrls.normalizeManifest('example.com/addon/'),
          'https://example.com/addon/manifest.json');
      expect(AddonTransportUrls.normalizeManifest(' https://a.b/manifest.json '),
          'https://a.b/manifest.json');
    });

    test('builds resource paths with extras', () {
      final uri = AddonTransportUrls.resource('https://a.b', 'catalog', 'movie', 'top',
          extra: {'search': 'o padrinho', 'skip': '20'});
      expect(uri.toString(), 'https://a.b/catalog/movie/top/search=o%20padrinho&skip=20.json');
      expect(AddonTransportUrls.resource('https://a.b', 'stream', 'series', 'tt1:2:3').toString(),
          'https://a.b/stream/series/tt1:2:3.json');
    });
  });

  group('AddonManifest', () {
    final manifest = AddonManifest.fromJson({
      'id': 'org.example',
      'name': 'Exemplo',
      'version': '1.2.0',
      'types': ['movie', 'series'],
      'idPrefixes': ['tt'],
      'resources': [
        'catalog',
        {'name': 'stream', 'types': ['movie'], 'idPrefixes': ['tt']},
      ],
      'catalogs': [
        {'type': 'movie', 'id': 'top', 'name': 'Populares', 'extra': [
          {'name': 'genre', 'options': ['Ação', 'Drama']},
          {'name': 'skip'},
        ]},
        {'type': 'movie', 'id': 'search', 'name': 'Pesquisa', 'extraRequired': ['search'], 'extraSupported': ['search']},
      ],
    });

    test('parses catalogs and extras', () {
      expect(manifest.catalogs, hasLength(2));
      expect(manifest.catalogs.first.isBrowsable, isTrue);
      expect(manifest.catalogs.first.genres, ['Ação', 'Drama']);
      expect(manifest.catalogs.last.supportsSearch, isTrue);
      expect(manifest.catalogs.last.isBrowsable, isFalse);
    });

    test('checks resource support by type and id prefix', () {
      expect(manifest.supports('stream', 'movie', 'tt123'), isTrue);
      expect(manifest.supports('stream', 'series', 'tt123'), isFalse);
      expect(manifest.supports('stream', 'movie', 'kitsu:1'), isFalse);
      expect(manifest.supports('meta', 'movie', 'tt123'), isFalse);
    });

    test('rejects manifests without id', () {
      expect(() => AddonManifest.fromJson({'name': 'x'}), throwsFormatException);
    });
  });

  test('sorts episodes and lists seasons with specials last', () {
    final meta = MetaDetail.fromJson({
      'id': 'tt1',
      'type': 'series',
      'name': 'Série',
      'videos': [
        {'id': 'tt1:2:1', 'title': 'B', 'season': 2, 'episode': 1},
        {'id': 'tt1:0:1', 'title': 'Especial', 'season': 0, 'episode': 1},
        {'id': 'tt1:1:2', 'title': 'A2', 'season': 1, 'episode': 2},
        {'id': 'tt1:1:1', 'title': 'A1', 'season': 1, 'episode': 1},
      ],
    });
    expect(meta.seasons, [1, 2, 0]);
    expect(meta.videos.first.id, 'tt1:0:1');
    expect(meta.isSeries, isTrue);
  });

  test('only direct http streams are playable', () {
    expect(StreamSource.fromJson({'url': 'https://x/y.mp4'}, 'A').isPlayable, isTrue);
    expect(StreamSource.fromJson({'infoHash': 'abc'}, 'A').isPlayable, isFalse);
  });
}
