import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/save_note.dart';
import 'notes_event.dart';
import 'notes_state.dart';

class NotesBloc extends Bloc<NotesEvent, NotesState> {
  final SaveNote saveNote;

  NotesBloc({required this.saveNote}) : super(NotesInitial()) {
    on<NoteSaved>(_onNoteSaved);
  }

  Future<void> _onNoteSaved(
    NoteSaved event,
    Emitter<NotesState> emit,
  ) async {
    debugPrint('[NotesBloc] Received event: NoteSaved (${event.rawText.length} chars)');
    final text = event.rawText.trim();
    if (text.isEmpty) return;

    debugPrint('[NotesBloc] Emitting state: NotesSaving()');
    emit(NotesSaving());

    final result = await saveNote(text);

    result.fold(
      (failure) {
        final state = NotesError(failure.message);
        debugPrint('[NotesBloc] SaveNote failed. Emitting state: $state');
        emit(state);
      },
      (count) {
        final state = NotesSaved(count);
        debugPrint('[NotesBloc] SaveNote succeeded. Emitting state: NotesSaved(chunkCount: $count)');
        emit(state);
      },
    );
  }
}
