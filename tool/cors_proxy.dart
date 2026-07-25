import 'dart:io';

const int _port = 8080;

const Map<String, String> _browserHeaders = {
  'User-Agent':
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/122.0 Safari/537.36',
  'Accept': 'text/html,application/xhtml+xml',
  'Accept-Language': 'en-US,en;q=0.9',
};

const Map<String, String> _staticTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff2': 'font/woff2',
};

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? _port : int.tryParse(args.first) ?? _port;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final client = HttpClient();
  final webRoot = Directory('build/web');

  stdout.writeln('CORS proxy listening on http://localhost:$port/?url=<page>');
  if (webRoot.existsSync()) {
    stdout.writeln('web build served from http://localhost:$port/');
  }

  await for (final request in server) {
    _applyCorsHeaders(request.response);

    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.ok;
      await request.response.close();
      continue;
    }

    final target = request.uri.queryParameters['url'];
    if (target == null || target.isEmpty) {
      if (await _serveStatic(request, webRoot)) continue;

      request.response
        ..statusCode = HttpStatus.badRequest
        ..write('Pass the page to fetch as ?url=<encoded url>');
      await request.response.close();
      continue;
    }

    try {
      final uri = Uri.parse(target);
      final upstream = await client.getUrl(uri);
      _browserHeaders.forEach(upstream.headers.set);

      final upstreamResponse = await upstream.close();
      final body = await upstreamResponse.fold<List<int>>(
        <int>[],
        (bytes, chunk) => bytes..addAll(chunk),
      );

      request.response
        ..statusCode = upstreamResponse.statusCode
        ..headers.contentType = ContentType.html
        ..add(body);

      stdout.writeln('${upstreamResponse.statusCode} ${body.length}b  $uri');
    } catch (error) {
      request.response
        ..statusCode = HttpStatus.badGateway
        ..write('Proxy request failed: $error');
      stderr.writeln('failed: $target -> $error');
    }

    await request.response.close();
  }
}

Future<bool> _serveStatic(HttpRequest request, Directory webRoot) async {
  if (!webRoot.existsSync()) return false;

  final file = _resolveStaticFile(webRoot, request.uri.path);
  if (file == null) return false;

  request.response
    ..statusCode = HttpStatus.ok
    ..headers.contentType = _contentTypeFor(file.path);
  await request.response.addStream(file.openRead());
  await request.response.close();
  return true;
}

File? _resolveStaticFile(Directory webRoot, String path) {
  final root = webRoot.absolute.uri.normalizePath();
  final requested = root.resolve(path == '/' ? 'index.html' : path.substring(1));

  if (!requested.normalizePath().toString().startsWith(root.toString())) {
    return null;
  }

  final file = File.fromUri(requested);
  if (file.existsSync()) return file;

  final index = File.fromUri(root.resolve('index.html'));
  return index.existsSync() ? index : null;
}

ContentType _contentTypeFor(String path) {
  for (final entry in _staticTypes.entries) {
    if (path.endsWith(entry.key)) return ContentType.parse(entry.value);
  }
  return ContentType.binary;
}

void _applyCorsHeaders(HttpResponse response) {
  response.headers
    ..set('Access-Control-Allow-Origin', '*')
    ..set('Access-Control-Allow-Methods', 'GET, OPTIONS')
    ..set('Access-Control-Allow-Headers', '*');
}
