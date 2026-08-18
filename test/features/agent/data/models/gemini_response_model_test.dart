import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/agent/data/models/gemini_response_model.dart';

void main() {
  group('GeminiResponseModel', () {
    test('should parse text response correctly', () {
      final json = {
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'Today is Sunday.'}
              ],
              'role': 'model'
            }
          }
        ]
      };

      final model = GeminiResponseModel.fromJson(json);

      expect(model.hasFunctionCall, isFalse);
      expect(model.textAnswer, 'Today is Sunday.');
      expect(model.functionCallName, null);
    });

    test('should parse functionCall response correctly', () {
      final json = {
        'candidates': [
          {
            'content': {
              'parts': [
                {
                  'functionCall': {
                    'name': 'getCurrentDateTime',
                    'args': <String, dynamic>{}
                  }
                }
              ],
              'role': 'model'
            }
          }
        ]
      };

      final model = GeminiResponseModel.fromJson(json);

      expect(model.hasFunctionCall, isTrue);
      expect(model.functionCallName, 'getCurrentDateTime');
      expect(model.functionCallArgs, isEmpty);
    });
  });
}
