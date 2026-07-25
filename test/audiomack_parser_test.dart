import 'dart:convert';
import 'dart:io';

import 'package:audiomack_playlists/models/song.dart';
import 'package:audiomack_playlists/services/audiomack_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Parses a real saved playlist page so the extraction logic is covered
/// without hitting the network.
void main() {
  const sourceUrl = 'https://audiomack.com/audiomack-hip-hop/playlist/26';

  final html = File('test/fixtures/playlist_26.html').readAsStringSync();

  test('reads playlist name, avatar and description', () {
    final playlist = AudiomackParser.parse(html, sourceUrl: sourceUrl);

    expect(playlist.name, 'The 26 Best Hip-Hop Songs of 2026… So Far');
    expect(playlist.description, 'The best Hip-Hop songs of 2026... So Far!');
    expect(playlist.avatarUrl, startsWith('https://i.audiomack.com/'));
    expect(playlist.curator, 'Audiomack Hip-Hop');
    expect(playlist.sourceUrl, sourceUrl);
  });

  test('reads every track with the fields the UI displays', () {
    final playlist = AudiomackParser.parse(html, sourceUrl: sourceUrl);

    expect(playlist.songs, hasLength(29));

    for (final song in playlist.songs) {
      expect(song.title, isNotEmpty, reason: 'every track needs a name');
      expect(song.artist, isNotEmpty, reason: 'every track needs an artist');
      expect(song.durationSeconds, greaterThan(0));
    }

    // Album is genuinely empty for singles, so at least confirm it is read
    // where the source provides one.
    expect(playlist.songs.any((song) => song.album.isNotEmpty), isTrue);
  });

  test('sums track durations for the header', () {
    final playlist = AudiomackParser.parse(html, sourceUrl: sourceUrl);

    // The page reports tracks_total_seconds: 4788 for this playlist.
    expect(playlist.totalDurationSeconds, 4788);
  });

  test('throws a readable error for a page with no playlist data', () {
    expect(
      () => AudiomackParser.parse('<html><body>nope</body></html>',
          sourceUrl: sourceUrl),
      throwsA(isA<ParseException>()),
    );
  });

  test('falls back to Open Graph tags when the Flight payload is gone', () {
    // Simulates Audiomack changing their frontend: metadata survives, and the
    // app should still name the playlist instead of failing.
    const stripped = '''
<html><head>
<meta property="og:title" content="My Mix: A playlist by Some Curator on Audiomack"/>
<meta property="og:description" content="Great songs &amp; more."/>
<meta property="og:image" content="https://i.audiomack.com/x/y.webp"/>
</head><body></body></html>''';

    final playlist = AudiomackParser.parse(stripped, sourceUrl: sourceUrl);

    expect(playlist.name, 'My Mix');
    expect(playlist.curator, 'Some Curator');
    expect(playlist.description, 'Great songs & more.');
    expect(playlist.songs, isEmpty);
  });

  test('reads a playlist whose object does not start with id and type', () {
    // audiomack.com/audiomack-africa/playlist/botw-afrosounds streams the
    // playlist nested under "data", with "type" far from the opening brace.
    const payload = r'''
3:["$","div",null,{"options":{"tracks":true},"data":{"id":35656038,'''
        r'''"url_slug":"botw-afrosounds","title":"Best of the Week: Afrosounds",'''
        r'''"description":"The best songs.","image":"https://i.audiomack.com/x.webp",'''
        r'''"type":"playlist","artist":{"name":"Audiomack Africa","type":"artist"},'''
        r'''"tracks":[{"id":"1","title":"Ojapiano","album":"Work of Art",'''
        r'''"duration":183,"uploader":{"name":"Kcee"}}]}}]''';

    final page = '<html><body><script>self.__next_f.push([1,'
        '${jsonEncode(payload)}])</script></body></html>';

    final playlist = AudiomackParser.parse(page, sourceUrl: sourceUrl);

    expect(playlist.name, 'Best of the Week: Afrosounds');
    expect(playlist.curator, 'Audiomack Africa');
    expect(playlist.songs.single.title, 'Ojapiano');
    expect(playlist.songs.single.artist, 'Kcee');
    expect(playlist.songs.single.durationSeconds, 183);
  });

  test('rejects the generic landing page served for a missing playlist', () {
    // A non-existent playlist slug answers HTTP 200 with Audiomack's home page,
    // which must not be reported as an empty playlist.
    const landingPage = '''
<html><head>
<meta property="og:title" content="Audiomack - Music platform empowering artists &amp; fans | Audiomack"/>
<meta property="og:type" content="website"/>
<meta property="og:url" content="https://audiomack.com/"/>
</head><body></body></html>''';

    expect(
      () => AudiomackParser.parse(landingPage, sourceUrl: sourceUrl),
      throwsA(isA<ParseException>()),
    );
  });

  group('duration formatting', () {
    Song songWith(int seconds) => Song(
          title: 't',
          artist: 'a',
          album: '',
          durationSeconds: seconds,
        );

    test('formats minutes and seconds', () {
      expect(songWith(232).formattedDuration, '3:52');
      expect(songWith(126).formattedDuration, '2:06');
      expect(songWith(60).formattedDuration, '1:00');
    });

    test('formats hours for long tracks', () {
      expect(songWith(3725).formattedDuration, '1:02:05');
    });

    test('marks a missing duration', () {
      expect(songWith(0).formattedDuration, '--:--');
    });
  });
}
