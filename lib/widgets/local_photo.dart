import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Shows a picture from the device:
///  * `bytes` given  -> Image.memory (browser photos)
///  * phone          -> Image.file(File(path))
///  * browser, path  -> Image.network (blob URL)
class LocalPhoto extends StatelessWidget {
  final String path;
  final Uint8List? bytes;
  final BoxFit fit;
  const LocalPhoto(
      {super.key, required this.path, this.bytes, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: Colors.grey.withOpacity(0.2),
      child: const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.grey),
      ),
    );
    if (bytes != null) {
      return Image.memory(bytes!,
          fit: fit, errorBuilder: (_, __, ___) => fallback);
    }
    if (kIsWeb) {
      return Image.network(path,
          fit: fit, errorBuilder: (_, __, ___) => fallback);
    }
    return Image.file(File(path),
        fit: fit, errorBuilder: (_, __, ___) => fallback);
  }
}
