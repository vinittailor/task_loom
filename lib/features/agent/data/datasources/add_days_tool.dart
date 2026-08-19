import 'package:flutter/foundation.dart';

/// Local tool implementation for native date arithmetic (adding/subtracting days).
class AddDaysTool {
  static const String name = 'addDaysToDate';
  static const bool isSensitive = false;

  /// Gemini tool declaration schema for `addDaysToDate`.
  static Map<String, dynamic> get declaration => {
        'name': name,
        'description':
            'Calculates the resulting date after adding or subtracting a specified number of days to/from a base date, correctly handling month lengths, year boundaries, and leap years natively.',
        'parameters': {
          'type': 'OBJECT',
          'properties': {
            'days': {
              'type': 'INTEGER',
              'description':
                  'Number of days to add (positive for future dates, negative for past dates). Required.',
            },
            'baseDate': {
              'type': 'STRING',
              'description':
                  'Optional ISO 8601 base date string (e.g. 2026-08-18). If omitted or invalid, defaults to the current date.',
            },
          },
          'required': ['days'],
        },
      };

  /// Executes date arithmetic deterministically using Dart's native `DateTime.add(Duration(days: n))`.
  static String execute({
    required int days,
    String? baseDate,
  }) {
    debugPrint('[AddDaysTool] Executing addDaysToDate: days=$days, baseDate="$baseDate"');

    DateTime base;
    if (baseDate != null && baseDate.trim().isNotEmpty) {
      base = DateTime.tryParse(baseDate.trim()) ?? DateTime.now();
    } else {
      base = DateTime.now();
    }

    final targetDate = base.add(Duration(days: days));
    final dateOnlyStr = targetDate.toIso8601String().split('T').first;
    final resultMsg =
        'Resulting date after adding $days day(s) to ${base.toIso8601String().split('T').first} is $dateOnlyStr (${targetDate.toIso8601String()}).';

    debugPrint('[AddDaysTool] Result: $resultMsg');
    return resultMsg;
  }
}
