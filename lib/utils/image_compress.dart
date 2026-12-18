import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Resize to `maxWidth` and re-encode as JPEG (quality 80).
/// Browsers give us big PNG/JPEG frames; this keeps them small enough
/// to be stored in the browser storage (about 5 MB limit).
Uint8List compressToJpeg(Uint8List bytes,
    {int maxWidth = 1080, int quality = 80}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes; // unknown format: keep as is
  final resized = decoded.width > maxWidth
      ? img.copyResize(decoded, width: maxWidth)
      : decoded;
  return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
}
