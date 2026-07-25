import 'package:flutter/material.dart';

class PlaylistAvatar extends StatelessWidget {
  const PlaylistAvatar({
    super.key,
    required this.url,
    this.size = 72,
    this.radius = 8,
  });

  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final source = url;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: source == null || source.isEmpty
            ? _placeholder(context)
            : Image.network(
                source,
                fit: BoxFit.cover,
                errorBuilder: (context, _, __) => _placeholder(context),
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : _placeholder(context),
              ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Icon(
        Icons.music_note,
        size: size * 0.4,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
