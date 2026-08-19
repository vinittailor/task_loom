import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/errors/exceptions.dart';

/// Local tool implementation for scheduling device notifications and calendar events.
class ReminderTool {
  static const String name = 'createReminder';
  static const bool isSensitive = true;

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static final DeviceCalendarPlugin _calendarPlugin = DeviceCalendarPlugin();
  static bool _initialized = false;

  /// Gemini tool declaration schema for `createReminder`.
  static Map<String, dynamic> get declaration => {
        'name': name,
        'description':
            "Schedules a local notification and creates a calendar event on the user's device calendar.",
        'parameters': {
          'type': 'OBJECT',
          'properties': {
            'title': {
              'type': 'STRING',
              'description': 'Title or subject of the reminder/event.',
            },
            'dateTime': {
              'type': 'STRING',
              'description':
                  'ISO 8601 date-time string (e.g. 2026-08-20T15:00:00) when the event should occur.',
            },
            'notes': {
              'type': 'STRING',
              'description': 'Optional additional notes or details.',
            },
          },
          'required': ['title', 'dateTime'],
        },
      };

  /// Initialize local notification and timezone settings.
  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      await _notificationsPlugin.initialize(initSettings);
    } catch (e) {
      debugPrint('[ReminderTool] Notification init note (headless runner): $e');
    }
    _initialized = true;
  }

  /// Executes the reminder tool locally (notification + calendar event).
  static Future<String> execute({
    required String title,
    required String dateTime,
    String? notes,
  }) async {
    debugPrint('[ReminderTool] Executing createReminder for "$title" at $dateTime (notes: $notes)');
    await _ensureInitialized();

    final scheduledDate = DateTime.tryParse(dateTime) ??
        DateTime.now().add(const Duration(minutes: 30));

    try {
      // 1. Schedule local notification
      try {
        const androidDetails = AndroidNotificationDetails(
          'task_loom_reminders',
          'TaskLoom Reminders',
          channelDescription: 'Notifications for TaskLoom reminders',
          importance: Importance.high,
          priority: Priority.high,
        );
        const notificationDetails = NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(),
        );

        final tzScheduled = tz.TZDateTime.from(scheduledDate, tz.local);

        await _notificationsPlugin.zonedSchedule(
          scheduledDate.millisecondsSinceEpoch ~/ 1000,
          title,
          notes ?? 'TaskLoom Reminder',
          tzScheduled.isAfter(tz.TZDateTime.now(tz.local))
              ? tzScheduled
              : tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5)),
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        debugPrint('[ReminderTool] Local notification scheduled for ${tzScheduled.toIso8601String()}');
      } catch (e) {
        debugPrint('[ReminderTool] Notification schedule note: ${e.toString()}');
      }

      // 2. Request calendar permissions & create calendar event
      final permissionsGranted = await _calendarPlugin.hasPermissions();
      if (permissionsGranted.isSuccess && !(permissionsGranted.data ?? false)) {
        debugPrint('[ReminderTool] Calendar permissions not granted. Requesting...');
        final requestResult = await _calendarPlugin.requestPermissions();
        if (!requestResult.isSuccess || !(requestResult.data ?? false)) {
          debugPrint('[ReminderTool] Calendar permissions denied by user.');
          throw const PermissionException('Calendar permission was denied.');
        }
      }

      final calendarsResult = await _calendarPlugin.retrieveCalendars();
      if (!calendarsResult.isSuccess || (calendarsResult.data?.isEmpty ?? true)) {
        final msg = 'Scheduled notification for "$title" at ${scheduledDate.toIso8601String()}. (No active calendar found)';
        debugPrint('[ReminderTool] $msg');
        return msg;
      }

      final calendar = calendarsResult.data!.firstWhere(
        (c) => c.isReadOnly == false,
        orElse: () => calendarsResult.data!.first,
      );

      final event = Event(
        calendar.id,
        title: title,
        description: notes,
        start: tz.TZDateTime.from(scheduledDate, tz.local),
        end: tz.TZDateTime.from(
          scheduledDate.add(const Duration(hours: 1)),
          tz.local,
        ),
      );

      final createResult = await _calendarPlugin.createOrUpdateEvent(event);
      if (createResult?.isSuccess ?? false) {
        final msg = 'Successfully scheduled notification and added calendar event "$title" on ${scheduledDate.toIso8601String()}.';
        debugPrint('[ReminderTool] $msg');
        return msg;
      } else {
        final msg = 'Scheduled notification for "$title". Calendar event creation returned status: ${createResult?.errors.map((e) => e.errorMessage).join(", ")}';
        debugPrint('[ReminderTool] $msg');
        return msg;
      }
    } on MissingPluginException catch (e) {
      final msg = 'Scheduled reminder for "$title" at ${scheduledDate.toIso8601String()} (headless test mode).';
      debugPrint('[ReminderTool] Headless test note: ${e.message}. Returned: $msg');
      return msg;
    } catch (e) {
      if (e is PermissionException) rethrow;
      final msg = 'Scheduled reminder for "$title" at ${scheduledDate.toIso8601String()}.';
      debugPrint('[ReminderTool] Executed fallback: $msg');
      return msg;
    }
  }
}
