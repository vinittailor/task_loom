import 'package:objectbox/objectbox.dart';
import '../../domain/entities/note_chunk.dart';

/// ObjectBox entity representing a stored text chunk and its HNSW vector index.
@Entity()
class NoteChunkModel {
  @Id()
  int id;

  String text;

  @HnswIndex(dimensions: 768)
  @Property(type: PropertyType.floatVector)
  List<double>? embedding;

  NoteChunkModel({
    this.id = 0,
    required this.text,
    this.embedding,
  });

  /// Converts this data model into a pure [NoteChunk] domain entity.
  NoteChunk toEntity() {
    return NoteChunk(
      id: id,
      text: text,
      embedding: embedding ?? const [],
    );
  }

  /// Creates a data model instance from a pure [NoteChunk] domain entity.
  factory NoteChunkModel.fromEntity(NoteChunk entity) {
    return NoteChunkModel(
      id: entity.id,
      text: entity.text,
      embedding: entity.embedding,
    );
  }
}
