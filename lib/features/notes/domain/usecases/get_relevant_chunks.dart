import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/note_chunk.dart';
import '../repositories/notes_repository.dart';

/// Domain usecase to retrieve the top relevant note chunks matching a query.
class GetRelevantChunks extends UseCase<List<NoteChunk>, String> {
  final NotesRepository repository;

  GetRelevantChunks(this.repository);

  @override
  Future<Either<Failure, List<NoteChunk>>> call(String params) {
    return repository.getRelevantChunks(params);
  }
}
