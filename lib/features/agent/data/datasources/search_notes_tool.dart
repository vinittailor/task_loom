import 'package:flutter/foundation.dart';
import '../../../notes/domain/usecases/get_relevant_chunks.dart';

/// Local tool implementation for retrieving relevant text chunks from the user's saved personal notes.
class SearchNotesTool {
  static const String name = 'searchNotes';
  static const bool isSensitive = false;

  /// Gemini tool declaration schema for `searchNotes`.
  static Map<String, dynamic> get declaration => {
        'name': name,
        'description':
            "Searches the user's saved personal notes and returns relevant text information matching a search query.",
        'parameters': {
          'type': 'OBJECT',
          'properties': {
            'query': {
              'type': 'STRING',
              'description':
                  'The search query or topic to look up in personal notes.',
            },
          },
          'required': ['query'],
        },
      };

  /// Executes vector retrieval over stored notes via [getRelevantChunks].
  static Future<String> execute(
    GetRelevantChunks getRelevantChunks,
    String query,
  ) async {
    debugPrint('[SearchNotesTool] Executing vector search for query: "$query"');
    final result = await getRelevantChunks(query);
    return result.fold(
      (failure) {
        final err = 'Error searching notes: ${failure.message}';
        debugPrint('[SearchNotesTool] $err');
        return err;
      },
      (chunks) {
        if (chunks.isEmpty) {
          final msg = 'No matching notes found for query "$query".';
          debugPrint('[SearchNotesTool] $msg');
          return msg;
        }
        final buffer = StringBuffer('Found ${chunks.length} matching note chunk(s):\n');
        for (int i = 0; i < chunks.length; i++) {
          buffer.writeln('${i + 1}. ${chunks[i].text}');
        }
        final output = buffer.toString().trim();
        debugPrint('[SearchNotesTool] Search completed. Returned ${chunks.length} chunk(s).');
        return output;
      },
    );
  }
}
