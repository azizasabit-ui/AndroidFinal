import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../utils/image_compress.dart';

// =====================================================================
//  LOCATION (geolocator)
// =====================================================================

/// Plain GPS fix (decoupled from the plugin so it is easy to test).
class GeoFix {
  final double latitude;
  final double longitude;
  final double accuracy; // meters
  final double altitude; // meters
  const GeoFix({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.altitude = 0,
  });
}

enum LocationIssue { serviceDisabled, denied, deniedForever, failed }

class LocationResult {
  final GeoFix? fix;
  final LocationIssue? issue;
  final String? message;

  const LocationResult.success(GeoFix this.fix)
      : issue = null,
        message = null;
  const LocationResult.failure(LocationIssue this.issue, [this.message])
      : fix = null;

  bool get ok => fix != null;
}

abstract class LocationGateway {
  Future<LocationResult> getCurrentLocation();
  Future<void> openLocationSettings();
  Future<void> openAppSettings();
}

class DeviceLocationGateway implements LocationGateway {
  @override
  Future<LocationResult> getCurrentLocation() async {
    try {
      // 1) is the GPS switched on at all?
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failure(LocationIssue.serviceDisabled);
      }
      // 2) do we have permission? ask if not asked yet
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.failure(LocationIssue.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failure(LocationIssue.deniedForever);
      }
      // 3) read the position
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 20));
      return LocationResult.success(GeoFix(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracy: pos.accuracy,
        altitude: pos.altitude,
      ));
    } on TimeoutException {
      return const LocationResult.failure(
          LocationIssue.failed, 'GPS took too long. Try again outdoors.');
    } catch (e) {
      return LocationResult.failure(LocationIssue.failed, '$e');
    }
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }
}

// =====================================================================
//  CAMERA + GALLERY (image_picker + permission_handler)
// =====================================================================

enum PhotoSource { camera, gallery }

enum PhotoIssue { cameraDenied, cameraDeniedForever, failed }

class PhotoResult {
  final String? path;
  final Uint8List? bytes; // browser only: the photo itself
  final PhotoIssue? issue;
  final String? message;

  const PhotoResult.photo(String this.path, {this.bytes})
      : issue = null,
        message = null;
  const PhotoResult.cancelled()
      : path = null,
        bytes = null,
        issue = null,
        message = null;
  const PhotoResult.failure(PhotoIssue this.issue, [this.message])
      : path = null,
        bytes = null;
}

abstract class MediaGateway {
  Future<PhotoResult> pick(PhotoSource source);

  /// Copies the picked file to permanent app storage (camera files live
  /// in a temporary cache that the OS may clean).
  Future<String> persistPhoto(String path);

  Future<void> openAppSettings();
}

class DeviceMediaGateway implements MediaGateway {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<PhotoResult> pick(PhotoSource source) async {
    try {
      if (source == PhotoSource.camera && !kIsWeb) {
        // The manifest declares CAMERA, so the OS requires the runtime grant.
        var status = await Permission.camera.status;
        if (!status.isGranted) status = await Permission.camera.request();
        if (status.isPermanentlyDenied) {
          return const PhotoResult.failure(PhotoIssue.cameraDeniedForever);
        }
        if (!status.isGranted) {
          return const PhotoResult.failure(PhotoIssue.cameraDenied);
        }
      }
      final file = await _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: 80, // JPEG compression
        maxWidth: 1080, // downscale big photos
      );
      if (file == null) return const PhotoResult.cancelled();
      if (kIsWeb) {
        // no files in the browser: keep the (compressed) bytes
        final bytes = compressToJpeg(await file.readAsBytes());
        return PhotoResult.photo(file.path, bytes: bytes);
      }
      return PhotoResult.photo(file.path);
    } catch (e) {
      return PhotoResult.failure(PhotoIssue.failed, '$e');
    }
  }

  @override
  Future<String> persistPhoto(String path) async {
    if (kIsWeb) return path; // browsers have no app folder
    try {
      final dir = await getApplicationDocumentsDirectory();
      final target =
          '${dir.path}/diary_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(path).copy(target);
      return target;
    } catch (_) {
      return path;
    }
  }

  @override
  Future<void> openAppSettings() async {
    await openAppSettings_();
  }
}

// permission_handler's top-level function (named to avoid recursion)
Future<bool> openAppSettings_() => openAppSettings();
