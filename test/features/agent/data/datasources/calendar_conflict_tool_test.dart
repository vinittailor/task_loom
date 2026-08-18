import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/agent/data/datasources/calendar_conflict_tool.dart';

void main() {
  group('CalendarConflictTool', () {
    test('declaration should contain correct schema metadata', () {
      final decl = CalendarConflictTool.declaration;
      expect(decl['name'], 'checkCalendarConflicts');
      expect(CalendarConflictTool.isSensitive, isFalse);
      expect(decl['parameters'], isA<Map<String, dynamic>>());
      final params = decl['parameters'] as Map<String, dynamic>;
      final properties = params['properties'] as Map<String, dynamic>;
      expect(properties, contains('dateTime'));
    });
  });
}
