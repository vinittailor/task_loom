import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/text_chunker.dart';
import '../../domain/entities/note_chunk.dart';
import '../../domain/repositories/notes_repository.dart';
import '../datasources/notes_local_data_source.dart';
import '../datasources/notes_remote_data_source.dart';
import '../models/note_chunk_model.dart';

class NotesRepositoryImpl implements NotesRepository {
  final NotesRemoteDataSource remoteDataSource;
  final NotesLocalDataSource localDataSource;

  NotesRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, int>> saveNote(String rawText) async {
    debugPrint('[NotesRepositoryImpl] saveNote called for raw text (${rawText.length} chars)');
    try {
      final chunks = chunkText(rawText);
      if (chunks.isEmpty) {
        debugPrint('[NotesRepositoryImpl] No chunks generated. Returning 0.');
        return const Right(0);
      }

      debugPrint('[NotesRepositoryImpl] Generating embeddings for ${chunks.length} chunk(s)...');
      final List<NoteChunkModel> models = [];
      for (int i = 0; i < chunks.length; i++) {
        final chunkText = chunks[i];
        final embedding = await remoteDataSource.getEmbedding(chunkText);
        models.add(NoteChunkModel(text: chunkText, embedding: embedding));
      }

      final savedCount = await localDataSource.saveChunks(models);
      debugPrint('[NotesRepositoryImpl] Successfully saved $savedCount chunks to ObjectBox.');
      return Right(savedCount);
    } on ServerException catch (e) {
      debugPrint('[NotesRepositoryImpl] ServerException: ${e.message}');
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode));
    } catch (e) {
      debugPrint('[NotesRepositoryImpl] Exception: ${e.toString()}');
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<NoteChunk>>> getRelevantChunks(
    String query, {
    int topK = 3,
  }) async {
    debugPrint('[NotesRepositoryImpl] getRelevantChunks called for query: "$query" (topK: $topK)');
    try {
      final queryEmbedding = await remoteDataSource.getEmbedding(query);
      final models = await localDataSource.searchNearestChunks(
        queryEmbedding,
        topK: topK,
      );

      final entities = models.map((m) => m.toEntity()).toList();
      debugPrint('[NotesRepositoryImpl] Mapped ${entities.length} NoteChunkModel(s) to NoteChunk domain entities.');
      return Right(entities);
    } on ServerException catch (e) {
      debugPrint('[NotesRepositoryImpl] ServerException: ${e.message}');
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode));
    } catch (e) {
      debugPrint('[NotesRepositoryImpl] Exception: ${e.toString()}');
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
