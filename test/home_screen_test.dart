import 'dart:io';

import 'package:audiomack_playlists/screens/home_screen.dart';
import 'package:audiomack_playlists/services/audiomack_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/fake_image_http.dart';

/// Drives the real UI against the saved page, so the widgets are exercised
/// with the same data the app sees in production.
void main() {
  setUpAll(useFakeImageHttpClient);

  final html = File('test/fixtures/playlist_26.html').readAsBytesSync();

  AudiomackService serviceReturning(List<int> body, {int status = 200}) {
    return AudiomackService(
      client: MockClient(
        (request) async => http.Response.bytes(body, status),
      ),
    );
  }

  Future<void> pumpAndParse(WidgetTester tester, AudiomackService service) async {
    await tester.pumpWidget(MaterialApp(home: HomeScreen(service: service)));
    // Tapped by label: FilledButton.icon builds a private subclass, so
    // find.byType(FilledButton) would not match it.
    await tester.tap(find.text('Parse'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows playlist name, description and track count', (tester) async {
    await pumpAndParse(tester, serviceReturning(html));

    expect(find.text('The 26 Best Hip-Hop Songs of 2026… So Far'), findsOne);
    expect(find.text('The best Hip-Hop songs of 2026... So Far!'), findsOne);
    expect(find.textContaining('29 songs'), findsOne);
    expect(find.textContaining('by Audiomack Hip-Hop'), findsOne);
  });

  testWidgets('opens the playlist and lists songs with all four fields',
      (tester) async {
    await pumpAndParse(tester, serviceReturning(html));

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    // First track: name, artist, album placeholder (a single) and duration.
    expect(find.text('ROOMS'), findsOne);
    expect(
      find.textContaining('Mike WiLL Made-It', findRichText: true),
      findsWidgets,
    );
    expect(find.text('3:52'), findsOne);

    // Scroll to a track that does carry an album name.
    await tester.dragUntilVisible(
      find.text('E85'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(find.text('E85'), findsOne);
    expect(find.text('Don Toliver'), findsOne);
    expect(find.text('OCTANE'), findsOne);
    expect(find.text('2:34'), findsOne);
  });

  testWidgets('surfaces a readable error instead of a blank list',
      (tester) async {
    await pumpAndParse(tester, serviceReturning(<int>[], status: 404));

    expect(find.textContaining('Playlist not found'), findsOne);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('re-parsing the same URL refreshes rather than duplicates',
      (tester) async {
    final service = serviceReturning(html);
    await pumpAndParse(tester, service);

    // The field is cleared after a successful parse, so retype the same URL.
    await tester.enterText(
      find.byType(TextField),
      'https://audiomack.com/audiomack-hip-hop/playlist/26',
    );
    // Tapped by label: FilledButton.icon builds a private subclass, so
    // find.byType(FilledButton) would not match it.
    await tester.tap(find.text('Parse'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_right), findsOne);
  });
}
