import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/features/notes/data/models/note_chunk_model.dart';
import 'package:task_loom/features/notes/domain/entities/note_chunk.dart';

void main() {
  group('NoteChunkModel', () {
    test('should convert to and from NoteChunk domain entity cleanly', () {
      const entity = NoteChunk(
        id: 1,
        text: 'Test note chunk',
        embedding: [0.1, 0.2, 0.3],
      );

      final model = NoteChunkModel.fromEntity(entity);

      expect(model.id, 1);
      expect(model.text, 'Test note chunk');
      expect(model.embedding, [0.1, 0.2, 0.3]);

      final backToEntity = model.toEntity();
      expect(backToEntity, entity);
    });
  });
}
