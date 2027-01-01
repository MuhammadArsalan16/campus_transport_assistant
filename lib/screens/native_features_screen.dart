import "../widgets/status_note.dart";
import "package:permission_handler/permission_handler.dart";
import 'dart:io';
import "package:flutter/foundation.dart";
import 'package:flutter/material.dart';
import '../services/device.dart';

class NativeFeaturesScreen extends StatefulWidget {
  const NativeFeaturesScreen({super.key});
  @override
  State<NativeFeaturesScreen> createState() => _NativeState();
}

class _NativeState extends State<NativeFeaturesScreen> {
  final mobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  late final readings = mobile ? motion() : null;
  String location = 'Allow location to calculate distances on this device.',
      status = '';
  String? photo;
  bool busy = false;
  Future<void> run(bool? camera) async {
    setState(() {
      busy = true;
      status = '';
    });
    try {
      if (camera == null) {
        location = await locate();
      } else {
        photo = await pick(camera) ?? photo;
      }
    } catch (e) {
      status = e is String
          ? e
          : 'Feature unavailable. Check hardware and permissions.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget panel(IconData icon, String title, String detail, Widget child) =>
        Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: Colors.teal),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(detail),
                const SizedBox(height: 10),
                child,
              ],
            ),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Native features')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (mobile)
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: openAppSettings,
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text("Permission settings"),
                ),
              ],
            ),
          panel(
            Icons.my_location,
            'Distance to stops',
            mobile ? location : 'Location permission unavailable on desktop.',
            FilledButton(
              onPressed: mobile && !busy ? () => run(null) : null,
              child: const Text('Locate me'),
            ),
          ),
          panel(
            Icons.camera_alt_outlined,
            'Issue photo',
            mobile
                ? 'Allow camera access to photograph an issue, or select a JPEG.'
                : 'Camera unavailable. Choose a file from your computer.',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  children: [
                    OutlinedButton(
                      onPressed: mobile && !busy ? () => run(true) : null,
                      child: const Text('Camera'),
                    ),
                    FilledButton(
                      onPressed: busy ? null : () => run(false),
                      child: const Text('Choose photo'),
                    ),
                  ],
                ),
                StatusNote(status),
                if (photo != null) ...[
                  kIsWeb
                      ? Image.network(
                          photo!,
                          height: 140,
                          errorBuilder: (_, _, _) =>
                              const Text("Preview unavailable"),
                        )
                      : Image.file(
                          File(photo!),
                          height: 140,
                          cacheWidth: 480,
                          errorBuilder: (_, _, _) =>
                              const Text('Preview unavailable'),
                        ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, photo),
                    child: const Text('Use photo'),
                  ),
                ],
              ],
            ),
          ),
          panel(
            Icons.sensors,
            'Accelerometer',
            'Phone movement along three axes',
            StreamBuilder<String>(
              stream: readings,
              builder: (_, s) => Text(
                !mobile || s.hasError
                    ? 'Sensor unavailable on this device.'
                    : s.data ?? 'Waiting for readings…',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
