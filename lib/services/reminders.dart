import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/bus_route.dart';

class Reminders {
  static const _channel = MethodChannel('campus/reminders');
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static DateTime nextTime(DateTime now, int hour, int minute) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    return today.isAfter(now)
        ? today
        : DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  static Future<String?> opened() async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('opened');
    } on PlatformException {
      return null;
    }
  }

  static Future<void> cancel(String id) async {
    if (supported) await _channel.invokeMethod<void>('cancel', {'id': id});
  }

  static Future<void> schedule(BusRoute route, DateTime when) async {
    final permission = await Permission.notification.request();
    if (!permission.isGranted) {
      throw PlatformException(
        code: 'permission',
        message: permission.isPermanentlyDenied
            ? 'Notifications blocked. Open settings to allow reminders.'
            : 'Permission denied. Tap Set reminder to retry.',
      );
    }
    if (!when.isAfter(DateTime.now())) {
      throw PlatformException(code: 'past', message: 'Choose a later time.');
    }
    await _channel.invokeMethod<void>('schedule', {
      'id': route.id,
      'number': route.routeNumber,
      'time': when.millisecondsSinceEpoch,
    });
  }
}
