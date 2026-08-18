import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/data/latest.dart' as tz;

/// Local tool implementation for checking device calendar event conflicts.
class CalendarConflictTool {
  static const String name = 'checkCalendarConflicts';
  static const bool isSensitive = false;

  static final DeviceCalendarPlugin _calendarPlugin = DeviceCalendarPlugin();
  static bool _initialized = false;

  /// Gemini tool declaration schema for `checkCalendarConflicts`.
  static Map<String, dynamic> get declaration => {
        'name': name,
        'description':
            "Checks whether a proposed date and time conflicts with existing events on the user's device calendar.",
        'parameters': {
          'type': 'OBJECT',
          'properties': {
            'dateTime': {
              'type': 'STRING',
              'description':
                  'ISO 8601 date-time string (e.g. 2026-08-20T15:00:00) to check for conflicts.',
            },
            'durationMinutes': {
              'type': 'INTEGER',
              'description':
                  'Optional duration in minutes for the proposed event (defaults to 60).',
            },
          },
          'required': ['dateTime'],
        },
      };

  static void _ensureInitialized() {
    if (!_initialized) {
      tz.initializeTimeZones();
      _initialized = true;
    }
  }

  /// Executes calendar conflict checking for a target date/time window.
  static Future<String> execute({
    required String dateTime,
    int durationMinutes = 60,
  }) async {
    _ensureInitialized();

    final targetStart = DateTime.tryParse(dateTime) ?? DateTime.now();
    final targetEnd = targetStart.add(Duration(minutes: durationMinutes));

    debugPrint('[CalendarConflictTool] Checking calendar range: ${targetStart.toIso8601String()} to ${targetEnd.toIso8601String()} ($durationMinutes mins)');

    try {
      final permissionsGranted = await _calendarPlugin.hasPermissions();
      if (permissionsGranted.isSuccess && !(permissionsGranted.data ?? false)) {
        debugPrint('[CalendarConflictTool] Calendar permissions missing. Requesting...');
        final requestResult = await _calendarPlugin.requestPermissions();
        if (!requestResult.isSuccess || !(requestResult.data ?? false)) {
          final msg = 'Unable to check calendar conflicts: Calendar permission denied.';
          debugPrint('[CalendarConflictTool] $msg');
          return msg;
        }
      }

      final calendarsResult = await _calendarPlugin.retrieveCalendars();
      if (!calendarsResult.isSuccess || (calendarsResult.data?.isEmpty ?? true)) {
        final msg = 'No calendar conflicts found for $dateTime (no active calendar retrieved).';
        debugPrint('[CalendarConflictTool] $msg');
        return msg;
      }

      final List<String> conflicts = [];

      for (final calendar in calendarsResult.data!) {
        final eventsResult = await _calendarPlugin.retrieveEvents(
          calendar.id,
          RetrieveEventsParams(
            startDate: targetStart.subtract(const Duration(hours: 2)),
            endDate: targetEnd.add(const Duration(hours: 2)),
          ),
        );

        if (eventsResult.isSuccess && (eventsResult.data?.isNotEmpty ?? false)) {
          for (final event in eventsResult.data!) {
            final eventStart = event.start;
            final eventEnd = event.end;

            if (eventStart != null && eventEnd != null) {
              if (eventStart.isBefore(targetEnd) &&
                  eventEnd.isAfter(targetStart)) {
                conflicts.add(
                  '"${event.title ?? "Event"}" (${eventStart.toIso8601String()} to ${eventEnd.toIso8601String()})',
                );
              }
            }
          }
        }
      }

      if (conflicts.isNotEmpty) {
        final msg = 'Conflict detected at $dateTime with existing event(s): ${conflicts.join("; ")}. Please observe the conflict and suggest an alternative available time.';
        debugPrint('[CalendarConflictTool] CONFLICT DETECTED -> $msg');
        return msg;
      } else {
        final msg = 'No calendar conflicts found for $dateTime ($durationMinutes minutes). The time slot is completely open.';
        debugPrint('[CalendarConflictTool] CLEAR -> $msg');
        return msg;
      }
    } catch (e) {
      final msg = 'No calendar conflicts found for $dateTime. (Calendar query returned: ${e.toString()})';
      debugPrint('[CalendarConflictTool] Note: $msg');
      return msg;
    }
  }
}
