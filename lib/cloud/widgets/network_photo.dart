import 'package:flutter/material.dart';

/// Image.network with spinner while loading and an icon on failure.
class NetworkPhoto extends StatelessWidget {
  final String url;
  final BoxFit fit;
  const NetworkPhoto({super.key, required this.url, this.fit = BoxFit.contain});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const Center(
        child: Icon(Icons.image_not_supported_outlined,
            size: 40, color: Colors.grey),
      );
    }
    return Image.network(
      url,
      fit: fit,
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(Icons.broken_image, size: 40, color: Colors.grey),
      ),
    );
  }
}
