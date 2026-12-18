import 'dart:convert';
import 'dart:typed_data';

/// LW13: one geotagged photo-diary entry (saved offline as JSON).
///
/// On phones the photo is a FILE (`photoPath`).
/// In the browser there are no files, so the photo itself is kept as bytes
/// (`photoBytes`) and saved inside the JSON as base64.
class DiaryEntry {
  final String id;
  final String photoPath;
  final Uint8List? photoBytes;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final String caption;

  const DiaryEntry({
    required this.id,
    required this.photoPath,
    required this.timestamp,
    required this.caption,
    this.photoBytes,
    this.latitude,
    this.longitude,
    this.accuracy,
  });

  bool get hasLocation => latitude != null && longitude != null;
  String get coordsText =>
      hasLocation ? formatCoords(latitude!, longitude!) : 'No GPS data';
  String get timeText => formatTimestamp(timestamp);

  Map<String, dynamic> toJson() => {
        'id': id,
        'photoPath': photoPath,
        'photoBase64': photoBytes == null ? null : base64Encode(photoBytes!),
        'timestamp': timestamp.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'caption': caption,
      };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    Uint8List? bytes;
    final b64 = json['photoBase64'] as String?;
    if (b64 != null && b64.isNotEmpty) {
      try {
        bytes = base64Decode(b64);
      } catch (_) {
        bytes = null;
      }
    }
    return DiaryEntry(
      id: json['id']?.toString() ?? '',
      photoPath: json['photoPath'] as String? ?? '',
      photoBytes: bytes,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      caption: json['caption'] as String? ?? '',
    );
  }
}

/// 43.2389° N, 76.8897° E
String formatCoords(double lat, double lon) =>
    '${lat.abs().toStringAsFixed(4)}° ${lat >= 0 ? 'N' : 'S'}, '
    '${lon.abs().toStringAsFixed(4)}° ${lon >= 0 ? 'E' : 'W'}';

/// 2026-11-24 14:30:15
String formatTimestamp(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}
