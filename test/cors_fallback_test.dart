import 'package:audiomack_playlists/services/audiomack_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _page = '''
<html><head>
<meta property="og:type" content="music.playlist">
<meta property="og:title" content="Best Of: A playlist by Audiomack Hip-Hop on Audiomack">
<meta property="og:image" content="https://assets.audiomack.com/cover.jpg">
<meta property="og:description" content="The best songs">
</head><body></body></html>
''';

void main() {
  const url = 'https://audiomack.com/audiomack-hip-hop/playlist/26';

  test('falls back to the next proxy when the local one is down',
      () async {
    final tried = <Uri>[];

    final service = AudiomackService(
      client: MockClient((request) async {
        tried.add(request.url);
        if (request.url.host == 'localhost') {
          throw http.ClientException('Connection refused', request.url);
        }
        return http.Response(_page, 200);
      }),
    );
    addTearDown(service.dispose);

    final playlist = await service.fetchPlaylist(url);

    expect(playlist.name, 'Best Of');
    if (kIsWeb) {
      expect(tried.first.host, 'localhost');
      expect(tried.first.port, Uri.base.port);
      expect(
        tried.map((source) => '${source.host}:${source.port}'),
        contains('localhost:8080'),
      );
      expect(tried.last.host, 'api.allorigins.win');
      expect(tried.last.queryParameters['url'], url);
      expect(tried.map((source) => source.host), isNot(contains('audiomack.com')));
    } else {
      expect(tried.map((source) => source.host), ['audiomack.com']);
    }
  });

  test('reports every proxy it tried when none of them answer',
      () async {
    final service = AudiomackService(
      client: MockClient((request) async {
        throw http.ClientException('Connection refused', request.url);
      }),
    );
    addTearDown(service.dispose);

    await expectLater(
      service.fetchPlaylist(url),
      throwsA(
        predicate(
          (error) => '$error'.contains('audiomack.com') &&
              (!kIsWeb ||
                  ('$error'.contains('localhost') &&
                      '$error'.contains('api.allorigins.win'))),
        ),
      ),
    );
  });

  test('an explicit CORS_PROXY value is the only source used',
      () async {
    final tried = <Uri>[];

    final service = AudiomackService(
      corsProxy: 'https://my-proxy.example/?url=',
      client: MockClient((request) async {
        tried.add(request.url);
        return http.Response(_page, 200);
      }),
    );
    addTearDown(service.dispose);

    await service.fetchPlaylist(url);

    expect(tried, hasLength(1));
    if (kIsWeb) {
      expect(tried.single.host, 'my-proxy.example');
      expect(tried.single.queryParameters['url'], url);
    }
  });
}
