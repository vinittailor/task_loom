import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/agent/data/datasources/date_time_tool.dart';

void main() {
  group('DateTimeTool', () {
    test('declaration should contain correct tool metadata', () {
      final decl = DateTimeTool.declaration;
      expect(decl['name'], 'getCurrentDateTime');
      expect(decl['description'], isNotEmpty);
      expect(decl['parameters'], isA<Map<String, dynamic>>());
    });

    test('execute should return valid ISO date string', () {
      final result = DateTimeTool.execute();
      expect(result, isNotEmpty);
      expect(DateTime.tryParse(result), isNotNull);
    });
  });
}
