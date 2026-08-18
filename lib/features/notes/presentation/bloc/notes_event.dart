import 'package:equatable/equatable.dart';

abstract class NotesEvent extends Equatable {
  const NotesEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the user submits a raw text note to be saved.
class NoteSaved extends NotesEvent {
  final String rawText;

  const NoteSaved(this.rawText);

  @override
  List<Object?> get props => [rawText];
}
