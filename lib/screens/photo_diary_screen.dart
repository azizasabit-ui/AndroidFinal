import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/diary_entry.dart';
import '../services/device_gateways.dart';
import '../storage/local_store.dart';
import '../widgets/local_photo.dart';
import 'web_camera_screen.dart';

/// LW13: Narxoz Geotagged Photo Diary.
/// Camera / gallery + GPS + caption -> saved offline -> scrollable feed.
class PhotoDiaryScreen extends StatefulWidget {
  final LocationGateway? location; // injectable for tests
  final MediaGateway? media;
  const PhotoDiaryScreen({super.key, this.location, this.media});

  @override
  State<PhotoDiaryScreen> createState() => _PhotoDiaryScreenState();
}

class _PhotoDiaryScreenState extends State<PhotoDiaryScreen> {
  late final LocationGateway _location =
      widget.location ?? DeviceLocationGateway();
  late final MediaGateway _media = widget.media ?? DeviceMediaGateway();
  late final LocalStore _store;
  final _caption = TextEditingController();

  String? _photoPath;
  Uint8List? _photoBytes; // browser: the photo itself
  DateTime? _photoTime;
  GeoFix? _fix;
  bool _locating = false;
  late List<DiaryEntry> _entries;

  @override
  void initState() {
    super.initState();
    _store = context.read<LocalStore>();
    _entries = _store.loadDiary(); // restore the diary from disk
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(text),
      ));
  }

  Future<void> _settingsDialog({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required Future<void> Function() onOpen,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(icon, size: 40),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Not now')),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onOpen();
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  // ---------------- camera / gallery ----------------
  /// In the browser image_picker cannot open a camera (it only shows a file
  /// chooser), so "Take Photo" opens our own live viewfinder there.
  Future<void> _takePhotoOnWeb() async {
    final bytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (_) => const WebCameraScreen()),
    );
    if (!mounted || bytes == null) return;
    setState(() {
      _photoPath = 'web-camera';
      _photoBytes = bytes;
      _photoTime = DateTime.now();
    });
    await _fetchLocation();
  }

  Future<void> _pick(PhotoSource source) async {
    if (kIsWeb && source == PhotoSource.camera) {
      await _takePhotoOnWeb();
      return;
    }
    final result = await _media.pick(source);
    if (!mounted) return;

    if (result.path != null) {
      setState(() {
        _photoPath = result.path;
        _photoBytes = result.bytes;
        _photoTime = DateTime.now();
      });
      // right after a NEW photo the user is at the place: lock the GPS
      if (source == PhotoSource.camera) await _fetchLocation();
      return;
    }

    switch (result.issue) {
      case PhotoIssue.cameraDenied:
        _snack('Camera permission denied. Allow it to take photos.');
        break;
      case PhotoIssue.cameraDeniedForever:
        await _settingsDialog(
          icon: Icons.no_photography_outlined,
          title: 'Camera is blocked',
          message: 'Camera access was denied with "Don\'t ask again". '
              'Android will not show the permission window any more. '
              'Open the app settings and allow the camera there.',
          actionLabel: 'Open app settings',
          onOpen: _media.openAppSettings,
        );
        break;
      case PhotoIssue.failed:
        _snack('Could not get the photo: ${result.message ?? 'unknown error'}');
        break;
      case null:
        break; // user closed the picker
    }
  }

  // ---------------- GPS ----------------
  Future<void> _fetchLocation() async {
    setState(() => _locating = true);
    final result = await _location.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (result.ok) _fix = result.fix;
    });
    if (result.ok) return;

    switch (result.issue!) {
      case LocationIssue.serviceDisabled:
        await _settingsDialog(
          icon: Icons.location_off_outlined,
          title: 'Turn on GPS',
          message: 'Location services are switched off on this device. '
              'Enable GPS to tag your photo with coordinates.',
          actionLabel: 'Open GPS settings',
          onOpen: _location.openLocationSettings,
        );
        break;
      case LocationIssue.denied:
        _snack('Location permission denied. The entry can still be saved '
            'without coordinates.');
        break;
      case LocationIssue.deniedForever:
        await _settingsDialog(
          icon: Icons.location_disabled_outlined,
          title: 'Location is blocked',
          message: 'Location access was denied with "Don\'t ask again". '
              'Open the app settings to allow it.',
          actionLabel: 'Open app settings',
          onOpen: _location.openAppSettings,
        );
        break;
      case LocationIssue.failed:
        _snack(result.message ?? 'Could not read the GPS position.');
        break;
    }
  }

  // ---------------- save / delete ----------------
  Future<void> _save() async {
    final path = _photoPath;
    if (path == null) {
      _snack('Take or pick a photo first');
      return;
    }
    final storedPath = kIsWeb ? '' : await _media.persistPhoto(path);
    if (!mounted) return;

    final caption = _caption.text.trim();
    final entry = DiaryEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      photoPath: storedPath,
      photoBytes: kIsWeb ? _photoBytes : null,
      timestamp: _photoTime ?? DateTime.now(),
      latitude: _fix?.latitude,
      longitude: _fix?.longitude,
      accuracy: _fix?.accuracy,
      caption: caption.isEmpty ? 'Untitled moment' : caption,
    );
    setState(() {
      _entries.insert(0, entry); // newest first
      _photoPath = null;
      _photoBytes = null;
      _photoTime = null;
      _fix = null;
      _caption.clear();
    });
    try {
      await _store.saveDiary(_entries);
      if (mounted) _snack('Saved to diary');
    } catch (e) {
      if (mounted) _snack('Could not save (storage full?): $e');
    }
  }

  Future<void> _delete(DiaryEntry entry) async {
    setState(() => _entries.removeWhere((e) => e.id == entry.id));
    await _store.saveDiary(_entries);
  }

  // ---------------- UI ----------------
  Widget _preview() {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        key: const ValueKey('photo-preview'),
        height: 240,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: _photoPath == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined,
                      size: 56, color: scheme.onSurfaceVariant),
                  const SizedBox(height: 8),
                  Text('No photo yet',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              )
            : SizedBox.expand(
                child: LocalPhoto(path: _photoPath!, bytes: _photoBytes)),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text('$label:',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          Expanded(child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _infoCard() {
    final fix = _fix;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _locating
            ? const Row(
                children: [
                  SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5)),
                  SizedBox(width: 12),
                  Text('Locking GPS...'),
                ],
              )
            : Column(
                children: [
                  _infoRow(Icons.place_outlined, 'Latitude',
                      fix == null ? '—' : fix.latitude.toStringAsFixed(6)),
                  _infoRow(Icons.place_outlined, 'Longitude',
                      fix == null ? '—' : fix.longitude.toStringAsFixed(6)),
                  _infoRow(Icons.gps_fixed, 'Accuracy',
                      fix == null ? '—' : '± ${fix.accuracy.toStringAsFixed(1)} m'),
                  _infoRow(Icons.terrain, 'Altitude',
                      fix == null ? '—' : '${fix.altitude.toStringAsFixed(1)} m'),
                  _infoRow(Icons.schedule, 'Timestamp',
                      _photoTime == null ? '—' : formatTimestamp(_photoTime!)),
                ],
              ),
      ),
    );
  }

  Widget _entryTile(DiaryEntry e) {
    return Card(
      key: ValueKey(e.id),
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
              width: 64,
              height: 64,
              child: LocalPhoto(path: e.photoPath, bytes: e.photoBytes)),
        ),
        title: Text(e.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${e.coordsText}\n${e.timeText}'),
        isThreeLine: true,
        trailing: IconButton(
          tooltip: 'Delete entry',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(e),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Narxoz Photo Journal')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _preview(),
              const SizedBox(height: 12),
              _infoCard(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _pick(PhotoSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Take Photo'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _pick(PhotoSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Pick Gallery'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _locating ? null : _fetchLocation,
                icon: _locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location),
                label: const Text('Fetch Current GPS Location'),
              ),
              const Divider(height: 32),
              TextField(
                key: const ValueKey('caption-field'),
                controller: _caption,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Caption',
                  hintText: 'Campus Quad at Narxoz',
                  prefixIcon: Icon(Icons.edit_note),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('save-entry'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('SAVE ENTRY TO DIARY'),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(Icons.menu_book_outlined),
                  const SizedBox(width: 8),
                  Text('Diary Entries (${_entries.length})',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              if (_entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No entries yet. Capture your first moment!',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ),
                )
              else
                for (final e in _entries) _entryTile(e),
            ],
          ),
        ),
      ),
    );
  }
}
