import 'dart:typed_data';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';

import '../utils/image_compress.dart';

/// A real camera viewfinder for the BROWSER (getUserMedia under the hood).
/// image_picker cannot open a camera on the web: it only shows a file chooser.
///
/// Uses `camera_web` (web only) through `camera_platform_interface`, so the
/// Android / iOS builds do NOT contain any camera plugin code.
/// This screen is opened only when `kIsWeb` is true.
///
/// Pops with the JPEG bytes of the photo (or null if closed).
class WebCameraScreen extends StatefulWidget {
  const WebCameraScreen({super.key});

  @override
  State<WebCameraScreen> createState() => _WebCameraScreenState();
}

class _WebCameraScreenState extends State<WebCameraScreen> {
  final CameraPlatform _camera = CameraPlatform.instance;
  int? _cameraId;
  List<CameraDescription> _cameras = [];
  int _index = 0;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    final id = _cameraId;
    if (id != null) _camera.dispose(id);
    super.dispose();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  String _friendly(CameraException e) {
    final code = e.code.toLowerCase();
    if (code.contains('denied') || code.contains('permission')) {
      return 'Camera access is blocked. Click the camera / lock icon in the '
          'address bar, allow the camera, then press Retry.';
    }
    if (code.contains('notfound') || code.contains('nocamera')) {
      return 'No camera found on this computer.';
    }
    return 'Camera error: ${e.description ?? e.code}';
  }

  Future<void> _start() async {
    try {
      _cameras = await _camera.availableCameras(); // browser asks permission
      if (_cameras.isEmpty) {
        _fail('No camera found on this computer.');
        return;
      }
      await _open(_index);
    } on CameraException catch (e) {
      _fail(_friendly(e));
    } catch (e) {
      _fail('Could not start the camera: $e');
    }
  }

  Future<void> _open(int index) async {
    final oldId = _cameraId;
    try {
      final id = await _camera.createCamera(
        _cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _camera.initializeCamera(id);
      if (!mounted) {
        await _camera.dispose(id);
        return;
      }
      setState(() {
        _cameraId = id;
        _index = index;
        _error = null;
      });
      if (oldId != null) await _camera.dispose(oldId);
    } on CameraException catch (e) {
      _fail(_friendly(e));
    }
  }

  void _retry() {
    setState(() => _error = null);
    _start();
  }

  Future<void> _shoot() async {
    final id = _cameraId;
    if (id == null || _busy) return;
    setState(() => _busy = true);
    try {
      final file = await _camera.takePicture(id);
      final bytes = compressToJpeg(await file.readAsBytes());
      if (mounted) Navigator.of(context).pop<Uint8List>(bytes);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not take the photo: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = _cameraId;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Camera'),
        actions: [
          if (_cameras.length > 1)
            IconButton(
              tooltip: 'Switch camera',
              icon: const Icon(Icons.cameraswitch_outlined),
              onPressed:
                  _busy ? null : () => _open((_index + 1) % _cameras.length),
            ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.no_photography_outlined,
                        size: 64, color: Colors.white70),
                    const SizedBox(height: 16),
                    Text(_error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white)),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            )
          : id == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Expanded(
                      child: ClipRect(child: _camera.buildPreview(id)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: _busy
                          ? const SizedBox(
                              width: 76,
                              height: 76,
                              child: CircularProgressIndicator())
                          : GestureDetector(
                              onTap: _shoot,
                              child: Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 4),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 60,
                                    height: 60,
                                    decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
    );
  }
}
