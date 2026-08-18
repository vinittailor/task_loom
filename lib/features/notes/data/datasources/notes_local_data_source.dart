import 'package:flutter/foundation.dart';
import '../../../../core/database/object_box.dart';
import '../../../../objectbox.g.dart';
import '../models/note_chunk_model.dart';

abstract class NotesLocalDataSource {
  /// Stores a batch of [NoteChunkModel]s in ObjectBox.
  Future<int> saveChunks(List<NoteChunkModel> chunks);

  /// Performs HNSW vector nearest neighbor search using [queryEmbedding].
  Future<List<NoteChunkModel>> searchNearestChunks(
    List<double> queryEmbedding, {
    int topK = 3,
  });
}

class NotesLocalDataSourceImpl implements NotesLocalDataSource {
  final ObjectBox objectBox;

  NotesLocalDataSourceImpl({required this.objectBox});

  Box<NoteChunkModel> get _box => objectBox.store.box<NoteChunkModel>();

  @override
  Future<int> saveChunks(List<NoteChunkModel> chunks) async {
    if (chunks.isEmpty) {
      debugPrint('[NotesLocalDataSource] saveChunks called with empty list.');
      return 0;
    }
    final ids = _box.putMany(chunks);
    debugPrint('[NotesLocalDataSource] Persisted ${ids.length} NoteChunkModel entities into ObjectBox.');
    return ids.length;
  }

  @override
  Future<List<NoteChunkModel>> searchNearestChunks(
    List<double> queryEmbedding, {
    int topK = 3,
  }) async {
    if (queryEmbedding.isEmpty) {
      debugPrint('[NotesLocalDataSource] searchNearestChunks called with empty embedding.');
      return [];
    }

    debugPrint('[NotesLocalDataSource] Performing HNSW nearest-neighbors search (topK: $topK, vector dims: ${queryEmbedding.length})');

    final query = _box
        .query(NoteChunkModel_.embedding.nearestNeighborsF32(
          queryEmbedding,
          topK,
        ))
        .build();

    try {
      final results = query.find();
      debugPrint('[NotesLocalDataSource] HNSW search returned ${results.length} matched NoteChunkModel(s).');
      return results;
    } finally {
      query.close();
    }
  }
}
