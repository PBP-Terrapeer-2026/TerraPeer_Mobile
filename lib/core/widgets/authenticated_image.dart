import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../network/api_client.dart';

/// Shows an image that needs the login token, such as a plant photo served by
/// `/api/v1/my-plants/{id}/photos/{photo}/image/`. `Image.network` cannot send
/// the token, so the bytes are fetched through [ApiClient] instead.
///
/// Photos on the server never change, so fetched bytes are kept in a small
/// in-memory cache shared by every [AuthenticatedImage].
class AuthenticatedImage extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final String? semanticLabel;

  const AuthenticatedImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.semanticLabel,
  });

  static const int _cacheSize = 60;
  static final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap();

  /// Clears cached photos, e.g. after logging out.
  static void clearCache() => _cache.clear();

  @override
  State<AuthenticatedImage> createState() => _AuthenticatedImageState();
}

class _AuthenticatedImageState extends State<AuthenticatedImage> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = _load();
  }

  @override
  void didUpdateWidget(AuthenticatedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _bytes = _load();
  }

  Future<Uint8List> _load() async {
    final cache = AuthenticatedImage._cache;
    final cached = cache.remove(widget.url);
    if (cached != null) {
      cache[widget.url] = cached; // most recently used goes last
      return cached;
    }
    final bytes = await context.read<ApiClient>().getBytes(widget.url);
    cache[widget.url] = bytes;
    while (cache.length > AuthenticatedImage._cacheSize) {
      cache.remove(cache.keys.first);
    }
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            fit: widget.fit,
            width: widget.width,
            height: widget.height,
            gaplessPlayback: true,
            semanticLabel: widget.semanticLabel,
            errorBuilder: (context, error, stackTrace) => _placeholder(colors, broken: true),
          );
        }
        return _placeholder(colors, broken: snapshot.hasError);
      },
    );
  }

  Widget _placeholder(ColorScheme colors, {required bool broken}) {
    return Container(
      width: widget.width,
      height: widget.height,
      color: colors.surfaceContainerHighest,
      alignment: Alignment.center,
      child: broken
          ? Icon(Icons.broken_image_outlined, color: colors.outline)
          : const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
    );
  }
}
