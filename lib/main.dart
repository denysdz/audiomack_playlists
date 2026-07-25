import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() => runApp(const AudiomackPlaylistsApp());

class AudiomackPlaylistsApp extends StatelessWidget {
  const AudiomackPlaylistsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Audiomack Playlists',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFA200),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
