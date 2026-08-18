import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/core/utils/text_chunker.dart';

void main() {
  group('text_chunker', () {
    test('should return empty list for empty string', () {
      expect(chunkText(''), isEmpty);
      expect(chunkText('   '), isEmpty);
    });

    test('should chunk text into 3-sentence groups', () {
      const text =
          'Sentence one. Sentence two. Sentence three. Sentence four. Sentence five.';
      final chunks = chunkText(text, maxSentencesPerChunk: 3);

      expect(chunks.length, 2);
      expect(chunks[0], 'Sentence one. Sentence two. Sentence three.');
      expect(chunks[1], 'Sentence four. Sentence five.');
    });

    test('should fallback to single chunk if no sentence terminators', () {
      const text = 'Single block of text without period';
      final chunks = chunkText(text);

      expect(chunks.length, 1);
      expect(chunks.first, text);
    });
  });
}
