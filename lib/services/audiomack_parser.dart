import 'dart:convert';

import '../models/playlist.dart';
import '../models/song.dart';

class ParseException implements Exception {
  ParseException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AudiomackParser {
  static const String _tracksAnchor = '"tracks":[';

  static const int _enclosingDepth = 3;

  static const String _flightPushPrefix = 'self.__next_f.push([1,';

  static Playlist parse(String html, {required String sourceUrl}) {
    final buffer = _rebuildFlightPayload(html);
    final json = _findPlaylistObject(buffer);

    if (json == null) {
      final fallback = _parseFromOpenGraph(html, sourceUrl: sourceUrl);
      if (fallback != null) return fallback;
      throw ParseException(
        'No playlist data found on this page. Check that the URL points at an '
        'Audiomack playlist.',
      );
    }

    final artist = json['artist'];
    final tracks = json['tracks'];

    return Playlist(
      name: _string(json['title']),
      avatarUrl: _string(json['image']).isNotEmpty
          ? _string(json['image'])
          : _string(json['image_base']),
      description: _string(json['description']),
      curator: artist is Map ? _string(artist['name']) : '',
      sourceUrl: sourceUrl,
      songs: tracks is List
          ? tracks.whereType<Map>().map(_songFromJson).toList()
          : const <Song>[],
    );
  }

  static Song _songFromJson(Map<dynamic, dynamic> json) {
    final uploader = json['uploader'];
    var artist = _string(json['artist']);
    if (artist.isEmpty && uploader is Map) {
      artist = _string(uploader['name']);
    }

    return Song(
      title: _string(json['title']),
      artist: artist,
      album: _string(json['album']),
      durationSeconds: _int(json['duration']),
      artworkUrl: _string(json['image']).isEmpty ? null : _string(json['image']),
    );
  }

  static String _rebuildFlightPayload(String html) {
    final buffer = StringBuffer();
    var index = html.indexOf(_flightPushPrefix);

    while (index != -1) {
      final stringStart = index + _flightPushPrefix.length;
      final literal = _readJsonStringLiteral(html, stringStart);
      if (literal != null) {
        final chunk = _tryDecodeString(literal);
        if (chunk != null) buffer.write(chunk);
      }
      index = html.indexOf(_flightPushPrefix, stringStart);
    }

    return buffer.toString();
  }

  static String? _tryDecodeString(String literal) {
    try {
      final decoded = jsonDecode(literal);
      return decoded is String ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static String? _readJsonStringLiteral(String source, int start) {
    if (start >= source.length || source[start] != '"') return null;

    for (var i = start + 1; i < source.length; i++) {
      final char = source[i];
      if (char == r'\') {
        i++;
        continue;
      }
      if (char == '"') return source.substring(start, i + 1);
    }
    return null;
  }

  static Map<String, dynamic>? _findPlaylistObject(String buffer) {
    final open = <int>[];
    var inString = false;

    for (var i = 0; i < buffer.length; i++) {
      final char = buffer[i];

      if (inString) {
        if (char == r'\') {
          i++;
        } else if (char == '"') {
          inString = false;
        }
        continue;
      }

      switch (char) {
        case '"':
          if (buffer.startsWith(_tracksAnchor, i)) {
            final playlist = _decodeEnclosing(buffer, open);
            if (playlist != null) return playlist;
          }
          inString = true;
        case '{':
          open.add(i);
        case '}':
          if (open.isNotEmpty) open.removeLast();
      }
    }
    return null;
  }

  static Map<String, dynamic>? _decodeEnclosing(String buffer, List<int> open) {
    for (final start in open.reversed.take(_enclosingDepth)) {
      final source = _readBalancedObject(buffer, start);
      if (source == null) continue;

      try {
        final decoded = jsonDecode(source);
        if (decoded is Map<String, dynamic> && _holdsTracks(decoded)) {
          return decoded;
        }
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  static bool _holdsTracks(Map<String, dynamic> json) {
    final tracks = json['tracks'];
    return tracks is List &&
        tracks.whereType<Map>().any((track) => track['title'] != null);
  }

  static String? _readBalancedObject(String source, int start) {
    var depth = 0;
    var inString = false;

    for (var i = start; i < source.length; i++) {
      final char = source[i];

      if (inString) {
        if (char == r'\') {
          i++;
        } else if (char == '"') {
          inString = false;
        }
        continue;
      }

      switch (char) {
        case '"':
          inString = true;
        case '{':
          depth++;
        case '}':
          depth--;
          if (depth == 0) return source.substring(start, i + 1);
      }
    }
    return null;
  }

  static Playlist? _parseFromOpenGraph(String html, {required String sourceUrl}) {
    final title = _metaContent(html, 'og:title');
    if (title == null) return null;

    final suffix = RegExp(r':\s*A playlist by (.+?) on Audiomack\s*$');
    final suffixMatch = suffix.firstMatch(title);

    final isPlaylistPage = _metaContent(html, 'og:type') == 'music.playlist' ||
        suffixMatch != null;
    if (!isPlaylistPage) return null;

    return Playlist(
      name: _unescapeHtml(
        suffixMatch == null ? title : title.substring(0, suffixMatch.start),
      ),
      avatarUrl: _unescapeHtml(_metaContent(html, 'og:image') ?? ''),
      description: _unescapeHtml(_metaContent(html, 'og:description') ?? ''),
      curator: _unescapeHtml(suffixMatch?.group(1) ?? ''),
      songs: const <Song>[],
      sourceUrl: sourceUrl,
    );
  }

  static String? _metaContent(String html, String property) {
    final pattern = RegExp(
      '<meta[^>]+(?:property|name)="${RegExp.escape(property)}"[^>]+content="([^"]*)"',
      caseSensitive: false,
    );
    return pattern.firstMatch(html)?.group(1);
  }

  static String _unescapeHtml(String value) => value
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  static String _string(Object? value) => value == null ? '' : value.toString();

  static int _int(Object? value) => switch (value) {
    int() => value,
    String() => int.tryParse(value) ?? 0,
    num() => value.round(),
    _ => 0,
  };
}
