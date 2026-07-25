import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/playlist.dart';
import 'audiomack_parser.dart';

class AudiomackService {
  AudiomackService({http.Client? client, String? corsProxy})
      : _client = client ?? http.Client(),
        _corsProxy = corsProxy ?? defaultCorsProxy;

  static const String autoCorsProxy = 'auto';

  static const String defaultCorsProxy = String.fromEnvironment(
    'CORS_PROXY',
    defaultValue: autoCorsProxy,
  );

  static const String bundledCorsProxy = 'http://localhost:8080/?url=';

  static const List<String> _autoProxies = [
    bundledCorsProxy,
    'https://api.allorigins.win/raw?url=',
  ];

  final http.Client _client;
  final String _corsProxy;

  static const Map<String, String> _nativeHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/122.0 Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  static const Map<String, String> _webHeaders = {
    'Accept': 'text/html,application/xhtml+xml',
  };

  Future<Playlist> fetchPlaylist(String url) async {
    final target = _normalise(url);
    final sources = _sources(target);

    final unavailable = <String>[];
    ParseException? reachedButFailed;

    for (final source in sources) {
      try {
        return await _fetchFrom(source, target);
      } on _SourceUnavailable catch (failure) {
        unavailable.add(failure.message);
      } on ParseException catch (failure) {
        reachedButFailed ??= failure;
      }
    }

    if (reachedButFailed != null) throw reachedButFailed;
    throw ParseException(_unavailableMessage(unavailable));
  }

  Future<Playlist> _fetchFrom(Uri request, Uri target) async {
    final http.Response response;
    try {
      response = await _client
          .get(request, headers: kIsWeb ? _webHeaders : _nativeHeaders)
          .timeout(const Duration(seconds: 20));
    } catch (error) {
      throw _SourceUnavailable('${request.host}: $error');
    }

    if (response.statusCode == 404) {
      throw ParseException('Playlist not found (404). Check the URL.');
    }
    if (response.statusCode != 200) {
      throw _SourceUnavailable('${request.host}: HTTP ${response.statusCode}');
    }

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);

    return AudiomackParser.parse(body, sourceUrl: target.toString());
  }

  List<Uri> _sources(Uri target) {
    if (!kIsWeb || _corsProxy.isEmpty) return <Uri>[target];
    if (_corsProxy != autoCorsProxy) return <Uri>[_wrap(_corsProxy, target)];

    final sources = <Uri>[_sameOriginProxy(target)];
    for (final proxy in _autoProxies) {
      final source = _wrap(proxy, target);
      if (!sources.contains(source)) sources.add(source);
    }
    return sources..add(target);
  }

  Uri _sameOriginProxy(Uri target) =>
      _wrap('${Uri.base.resolve('/')}?url=', target);

  Uri _wrap(String proxy, Uri target) =>
      Uri.parse('$proxy${Uri.encodeComponent(target.toString())}');

  String _unavailableMessage(List<String> failures) {
    if (failures.isEmpty) return 'Could not load the playlist page.';

    return 'Could not load the page (${failures.join('; ')}). Start the '
        'bundled proxy with "dart run tool/cors_proxy.dart", run the whole web '
        'setup with "tool/run_web.sh", or point the app at another proxy with '
        '--dart-define=CORS_PROXY=...';
  }

  Uri _normalise(String url) {
    var input = url.trim();
    if (input.isEmpty) throw ParseException('Enter a playlist URL.');
    if (!input.startsWith('http://') && !input.startsWith('https://')) {
      input = 'https://$input';
    }

    final uri = Uri.tryParse(input);
    if (uri == null || uri.host.isEmpty) {
      throw ParseException('"$url" is not a valid URL.');
    }
    return uri;
  }

  void dispose() => _client.close();
}

class _SourceUnavailable implements Exception {
  _SourceUnavailable(this.message);

  final String message;
}
