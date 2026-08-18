import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/agent/data/datasources/reminder_tool.dart';

void main() {
  group('ReminderTool', () {
    test('declaration should contain correct schema metadata', () {
      final decl = ReminderTool.declaration;
      expect(decl['name'], 'createReminder');
      expect(ReminderTool.isSensitive, isTrue);
      expect(decl['parameters'], isA<Map<String, dynamic>>());
      final params = decl['parameters'] as Map<String, dynamic>;
      final properties = params['properties'] as Map<String, dynamic>;
      expect(properties, contains('title'));
      expect(properties, contains('dateTime'));
      expect(properties, contains('notes'));
    });
  });
}
