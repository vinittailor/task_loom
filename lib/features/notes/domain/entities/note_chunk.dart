import 'package:equatable/equatable.dart';

/// Pure domain entity representing a single text chunk of a note and its vector embedding.
class NoteChunk extends Equatable {
  final int id;
  final String text;
  final List<double> embedding;

  const NoteChunk({
    required this.id,
    required this.text,
    required this.embedding,
  });

  @override
  List<Object?> get props => [id, text, embedding];
}
