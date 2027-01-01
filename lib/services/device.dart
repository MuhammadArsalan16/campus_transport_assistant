import "package:flutter/foundation.dart";
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';

Future<String> locate() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    return 'Turn on location services.';
  }
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
  if (p == LocationPermission.deniedForever) {
    return "Location is blocked. Open permission settings to allow access.";
  }
  if (p != LocationPermission.always && p != LocationPermission.whileInUse) {
    return 'Location permission denied. Check device settings.';
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(timeLimit: Duration(seconds: 15)),
  );
  String km(double lat, double lon) =>
      (Geolocator.distanceBetween(pos.latitude, pos.longitude, lat, lon) / 1000)
          .toStringAsFixed(2);
  return '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}\nApproximate stops (straight line)\nNamal Main Gate  ${km(32.670, 71.854)} km\nMianwali City  ${km(32.5741, 71.5264)} km';
}

Future<String?> pick(bool camera) async {
  if (camera &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      !(await Permission.camera.request()).isGranted) {
    throw await Permission.camera.isPermanentlyDenied
        ? 'Camera blocked. Open permission settings.'
        : 'Camera denied. Tap Camera to retry.';
  }
  final photo = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1440,
    imageQuality: 82,
  );
  if (photo != null) {
    if (await photo.length() >= 10 * 1024 * 1024) {
      throw "Choose a photo smaller than 10 MB.";
    }
    final signature = await photo
        .openRead(0, 3)
        .expand((chunk) => chunk)
        .toList();
    if (signature.length != 3 ||
        signature[0] != 255 ||
        signature[1] != 216 ||
        signature[2] != 255) {
      throw "Choose a JPEG photo.";
    }
  }
  return photo?.path;
}

Stream<String> motion() =>
    accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 300))
        .map(
          (e) =>
              'X  ${e.x.toStringAsFixed(2)}    Y  ${e.y.toStringAsFixed(2)}    Z  ${e.z.toStringAsFixed(2)} m/s²',
        )
        .timeout(const Duration(seconds: 4));
