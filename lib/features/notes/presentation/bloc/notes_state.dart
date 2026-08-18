import 'package:equatable/equatable.dart';

abstract class NotesState extends Equatable {
  const NotesState();

  @override
  List<Object?> get props => [];
}

class NotesInitial extends NotesState {}

class NotesSaving extends NotesState {}

class NotesSaved extends NotesState {
  final int chunkCount;

  const NotesSaved(this.chunkCount);

  @override
  List<Object?> get props => [chunkCount];
}

class NotesError extends NotesState {
  final String message;

  const NotesError(this.message);

  @override
  List<Object?> get props => [message];
}
