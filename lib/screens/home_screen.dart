import 'package:flutter/material.dart';

import '../models/playlist.dart';
import '../services/audiomack_parser.dart';
import '../services/audiomack_service.dart';
import '../widgets/playlist_avatar.dart';
import 'playlist_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.service});

  final AudiomackService? service;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _exampleUrl =
      'https://audiomack.com/audiomack-hip-hop/playlist/26';

  late final AudiomackService _service = widget.service ?? AudiomackService();
  final _controller = TextEditingController(text: _exampleUrl);
  final _playlists = <Playlist>[];

  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final url = _controller.text.trim();
    if (url.isEmpty || _isLoading) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final playlist = await _service.fetchPlaylist(url);
      if (!mounted) return;
      setState(() {
        final existing = _playlists.indexWhere(
          (item) => item.sourceUrl == playlist.sourceUrl,
        );
        if (existing == -1) {
          _playlists.insert(0, playlist);
        } else {
          _playlists[existing] = playlist;
        }
        _controller.clear();
      });
    } on ParseException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not load playlist: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Audiomack Playlists')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              _buildInputBar(),
              if (_error != null) _buildError(_error!),
              Expanded(
                child: _playlists.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _playlists.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) =>
                            _buildPlaylistTile(_playlists[index]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              autocorrect: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _load(),
              decoration: const InputDecoration(
                labelText: 'Playlist URL',
                hintText: _exampleUrl,
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _isLoading ? null : _load,
              icon: _isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download),
              label: Text(_isLoading ? 'Loading' : 'Parse'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.queue_music,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Paste an Audiomack playlist URL above to parse it.\n'
              'Add as many playlists as you like.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistTile(Playlist playlist) {
    final subtitleParts = [
      if (playlist.curator.isNotEmpty) 'by ${playlist.curator}',
      '${playlist.songs.length} '
          '${playlist.songs.length == 1 ? "song" : "songs"}',
    ];

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      leading: PlaylistAvatar(url: playlist.avatarUrl),
      title: Text(
        playlist.name.isEmpty ? 'Untitled playlist' : playlist.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(subtitleParts.join(' · ')),
          if (playlist.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              playlist.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlaylistScreen(playlist: playlist)),
      ),
    );
  }
}
