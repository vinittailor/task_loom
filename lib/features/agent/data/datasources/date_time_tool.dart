import 'package:flutter/foundation.dart';

/// Local tool implementation for getting current device date and time.
class DateTimeTool {
  static const String name = 'getCurrentDateTime';
  static const bool isSensitive = false;

  /// Gemini tool declaration schema for `getCurrentDateTime`.
  static Map<String, dynamic> get declaration => {
        'name': name,
        'description':
            "Returns the user's current device local date and time in ISO 8601 format.",
        'parameters': {
          'type': 'OBJECT',
          'properties': <String, dynamic>{},
        },
      };

  /// Executes the tool locally and returns current formatted DateTime.
  static String execute() {
    final now = DateTime.now().toIso8601String();
    debugPrint('[DateTimeTool] Executed locally -> $now');
    return now;
  }
}
