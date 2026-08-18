import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/notes_repository.dart';

/// Domain usecase to chunk, embed, and store a raw text note.
class SaveNote extends UseCase<int, String> {
  final NotesRepository repository;

  SaveNote(this.repository);

  @override
  Future<Either<Failure, int>> call(String params) {
    return repository.saveNote(params);
  }
}
