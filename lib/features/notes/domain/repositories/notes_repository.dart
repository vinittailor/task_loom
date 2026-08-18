import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/note_chunk.dart';

/// Domain contract for Notes repository operations.
abstract class NotesRepository {
  /// Chunks raw text, embeds each chunk, and stores them in local database.
  /// Returns the saved chunk count on success.
  Future<Either<Failure, int>> saveNote(String rawText);

  /// Embeds the query and retrieves the top-K relevant [NoteChunk]s using vector search.
  Future<Either<Failure, List<NoteChunk>>> getRelevantChunks(
    String query, {
    int topK = 3,
  });
}
