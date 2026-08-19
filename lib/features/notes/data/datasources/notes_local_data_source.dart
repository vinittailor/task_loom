import 'package:flutter/foundation.dart';
import '../../../../core/database/object_box.dart';
import '../../../../objectbox.g.dart';
import '../models/note_chunk_model.dart';

abstract class NotesLocalDataSource {
  /// Stores a batch of [NoteChunkModel]s in ObjectBox or in-memory fallback.
  Future<int> saveChunks(List<NoteChunkModel> chunks);

  /// Performs HNSW vector nearest neighbor search using [queryEmbedding].
  Future<List<NoteChunkModel>> searchNearestChunks(
    List<double> queryEmbedding, {
    int topK = 3,
  });
}

class NotesLocalDataSourceImpl implements NotesLocalDataSource {
  final ObjectBox objectBox;
  final List<NoteChunkModel> _inMemoryFallback = [];

  NotesLocalDataSourceImpl({required this.objectBox});

  Box<NoteChunkModel>? get _box {
    try {
      return objectBox.store.box<NoteChunkModel>();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int> saveChunks(List<NoteChunkModel> chunks) async {
    if (chunks.isEmpty) {
      debugPrint('[NotesLocalDataSource] saveChunks called with empty list.');
      return 0;
    }
    final box = _box;
    if (box != null) {
      final ids = box.putMany(chunks);
      debugPrint('[NotesLocalDataSource] Persisted ${ids.length} NoteChunkModel entities into ObjectBox.');
      return ids.length;
    } else {
      _inMemoryFallback.addAll(chunks);
      debugPrint('[NotesLocalDataSource] Saved ${chunks.length} NoteChunkModel entities in headless in-memory store.');
      return chunks.length;
    }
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

    final box = _box;
    if (box != null) {
      debugPrint('[NotesLocalDataSource] Performing HNSW nearest-neighbors search (topK: $topK, vector dims: ${queryEmbedding.length})');
      final query = box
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
    } else {
      debugPrint('[NotesLocalDataSource] Headless in-memory search returned ${_inMemoryFallback.length} chunk(s).');
      return _inMemoryFallback.take(topK).toList();
    }
  }
}
