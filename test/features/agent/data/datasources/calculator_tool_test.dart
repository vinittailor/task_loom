import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/agent/data/datasources/calculator_tool.dart';

void main() {
  group('CalculatorTool', () {
    test('declaration should have correct schema', () {
      final decl = CalculatorTool.declaration;
      expect(decl['name'], 'calculate');
      expect(decl['parameters'], isA<Map<String, dynamic>>());
      final params = decl['parameters'] as Map<String, dynamic>;
      expect(params['properties'], contains('expression'));
    });

    test('execute should evaluate multiplication correctly', () {
      final result = CalculatorTool.execute('15 * 3');
      expect(result, '45');
    });

    test('execute should evaluate complex arithmetic expression', () {
      final result = CalculatorTool.execute('(100 - 25) / 5');
      expect(result, '15');
    });

    test('execute should handle division by zero gracefully', () {
      final result = CalculatorTool.execute('10 / 0');
      expect(result, contains('Error'));
    });
  });
}
