class Song {
  const Song({
    required this.title,
    required this.artist,
    required this.album,
    required this.durationSeconds,
    this.artworkUrl,
  });

  final String title;
  final String artist;
  final String album;
  final int durationSeconds;
  final String? artworkUrl;

  String get formattedDuration {
    if (durationSeconds <= 0) return '--:--';
    final hours = durationSeconds ~/ 3600;
    final minutes = (durationSeconds % 3600) ~/ 60;
    final seconds = durationSeconds % 60;
    final paddedSeconds = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:$paddedSeconds';
    }
    return '$minutes:$paddedSeconds';
  }
}
