import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/bus_route.dart';
import '../services/reminders.dart';
import 'status_note.dart';

class RideReminder extends StatefulWidget {
  const RideReminder(this.route, {super.key});
  final BusRoute route;
  @override
  State<RideReminder> createState() => _RideReminderState();
}

class _RideReminderState extends State<RideReminder> {
  String message = '';
  bool busy = false;
  Future<void> change(bool cancel) async {
    setState(() => busy = true);
    try {
      if (cancel) {
        await Reminders.cancel(widget.route.id);
        message = 'Reminder cleared.';
      } else {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(
            DateTime.now().add(const Duration(minutes: 15)),
          ),
          helpText: 'Next reminder for ${widget.route.routeNumber}',
        );
        if (time == null || !mounted) return;
        final when = Reminders.nextTime(DateTime.now(), time.hour, time.minute);
        final date = MaterialLocalizations.of(context).formatMediumDate(when);
        final label = time.format(context);
        await Reminders.schedule(widget.route, when);
        message =
            'Reminder set for $date around $label. Android may delay delivery.';
      }
    } on PlatformException catch (e) {
      message = e.message ?? 'Could not set reminder.';
    } catch (_) {
      message = 'Reminders unavailable. Check notification settings.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pickup reminder',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text(
            'Allow notifications for a one-time bus reminder. A new time replaces the previous one for this route.',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed: busy ? null : () => change(false),
                icon: const Icon(Icons.notifications_outlined),
                label: const Text('Set reminder'),
              ),
              TextButton(
                onPressed: busy ? null : () => change(true),
                child: const Text('Cancel reminder'),
              ),
              IconButton(
                tooltip: 'Notification settings',
                onPressed: openAppSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          StatusNote(message),
        ],
      ),
    ),
  );
}
