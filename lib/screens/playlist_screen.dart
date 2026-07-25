import 'package:flutter/material.dart';

import '../models/playlist.dart';
import '../models/song.dart';
import '../widgets/playlist_avatar.dart';

class PlaylistScreen extends StatelessWidget {
  const PlaylistScreen({super.key, required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          playlist.name.isEmpty ? 'Playlist' : playlist.name,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: playlist.songs.isEmpty
          ? ListView(children: [_buildHeader(context), _buildNoTracks(context)])
          : ListView.separated(
              itemCount: playlist.songs.length + 1,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) => index == 0
                  ? _buildHeader(context)
                  : _buildSongTile(context, playlist.songs[index - 1], index),
            ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlaylistAvatar(url: playlist.avatarUrl, size: 120, radius: 12),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.name.isEmpty ? 'Untitled playlist' : playlist.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (playlist.curator.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        playlist.curator,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      '${playlist.songs.length} songs · '
                      '${_formatTotal(playlist.totalDurationSeconds)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (playlist.description.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(playlist.description, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }

  Widget _buildSongTile(BuildContext context, Song song, int position) {
    final theme = Theme.of(context);
    final album = song.album.isEmpty ? '—' : song.album;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: SizedBox(
        width: 68,
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$position',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            PlaylistAvatar(url: song.artworkUrl, size: 44, radius: 6),
          ],
        ),
      ),
      title: Text(
        song.title.isEmpty ? 'Unknown title' : song.title,
        maxLines: 2,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          _buildField(context, Icons.person_outline, song.artist),
          _buildField(context, Icons.album_outlined, album),
        ],
      ),
      trailing: Text(
        song.formattedDuration,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildField(BuildContext context, IconData icon, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTotal(int seconds) {
    if (seconds <= 0) return 'unknown length';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
  }

  Widget _buildNoTracks(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      child: Center(
        child: Text(
          'No tracks could be read from this page.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
