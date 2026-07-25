import 'song.dart';

class Playlist {
  const Playlist({
    required this.name,
    required this.avatarUrl,
    required this.description,
    required this.songs,
    required this.sourceUrl,
    this.curator = '',
  });

  final String name;
  final String avatarUrl;
  final String description;
  final String curator;
  final List<Song> songs;
  final String sourceUrl;

  int get totalDurationSeconds =>
      songs.fold(0, (sum, song) => sum + song.durationSeconds);
}
