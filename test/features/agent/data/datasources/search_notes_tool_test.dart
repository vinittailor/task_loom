import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/agent/data/datasources/search_notes_tool.dart';

void main() {
  group('SearchNotesTool', () {
    test('declaration should contain correct schema metadata', () {
      final decl = SearchNotesTool.declaration;
      expect(decl['name'], 'searchNotes');
      expect(SearchNotesTool.isSensitive, isFalse);
      expect(decl['parameters'], isA<Map<String, dynamic>>());
      final params = decl['parameters'] as Map<String, dynamic>;
      expect(params['properties'], contains('query'));
    });
  });
}
