import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/errors/exceptions.dart';

abstract class NotesRemoteDataSource {
  /// Calls Gemini embedding API to generate a float vector using automatic model fallback.
  Future<List<double>> getEmbedding(String text);
}

class NotesRemoteDataSourceImpl implements NotesRemoteDataSource {
  final Dio dio;

  /// Ordered list of candidate embedding models for fallback handling.
  static const List<String> _candidateModels = [
    'gemini-embedding-2',
    'text-embedding-004',
    'embedding-001',
  ];

  NotesRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<double>> getEmbedding(String text) async {
    final preview = text.length > 50 ? '${text.substring(0, 50)}...' : text;
    debugPrint('[NotesRemoteDataSource] Requesting embedding for text: "$preview" (${text.length} chars)');

    String lastErrorMsg = 'All embedding models failed.';
    int? lastStatusCode;

    for (final modelName in _candidateModels) {
      try {
        debugPrint('[NotesRemoteDataSource] Trying model "$modelName" POST to /v1beta/models/$modelName:embedContent');

        final response = await dio.post(
          '/v1beta/models/$modelName:embedContent',
          data: {
            'model': 'models/$modelName',
            'content': {
              'parts': [
                {'text': text}
              ],
            },
          },
        );

        if (response.statusCode == 200 && response.data != null) {
          final data = response.data as Map<String, dynamic>;
          final embeddingObj = data['embedding'] as Map<String, dynamic>?;
          final values = embeddingObj?['values'] as List<dynamic>?;

          if (values != null && values.isNotEmpty) {
            final vector = values.map((e) => (e as num).toDouble()).toList();
            debugPrint('[NotesRemoteDataSource] Model "$modelName" succeeded -> ${vector.length} dimensions.');
            return vector;
          }
        }
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode;
        final errorResponseBody = e.response?.data;
        String rawMsg = e.message ?? 'Dio request failed';

        if (errorResponseBody != null) {
          if (errorResponseBody is Map && errorResponseBody.containsKey('error')) {
            final errorMap = errorResponseBody['error'];
            if (errorMap is Map && errorMap.containsKey('message')) {
              rawMsg = errorMap['message'].toString();
            }
          } else {
            rawMsg = errorResponseBody.toString();
          }
        }

        lastStatusCode = statusCode;
        lastErrorMsg = _parseGeminiApiError(statusCode, rawMsg);
        debugPrint('[NotesRemoteDataSource] Model "$modelName" returned HTTP $statusCode: $lastErrorMsg. Trying next model...');
      } catch (e) {
        lastErrorMsg = e.toString();
        debugPrint('[NotesRemoteDataSource] Model "$modelName" error: $e. Trying next model...');
      }
    }

    debugPrint('[NotesRemoteDataSource] All candidate embedding models failed.');
    throw ServerException(
      message: lastErrorMsg,
      statusCode: lastStatusCode,
    );
  }

  /// Maps raw Gemini API error response and HTTP status codes into clear user-friendly guidance.
  static String _parseGeminiApiError(int? statusCode, String rawMsg) {
    if (statusCode == 429) {
      final retryMatch = RegExp(r'retry in ([0-9.]+[ms]*)').firstMatch(rawMsg);
      final retryTime = retryMatch != null ? ' (Please retry in ${retryMatch.group(1)})' : '';
      return 'Free-tier rate limit/quota reached for Gemini Embedding API$retryTime. Please wait a moment before retrying.';
    } else if (statusCode == 401 || statusCode == 403) {
      return 'Gemini API Key is invalid or unauthorized. Please check your GEMINI_API_KEY in .env.';
    } else if (statusCode == 404) {
      return 'Requested Gemini embedding model is not supported or not found for this API key.';
    } else if (statusCode != null && statusCode >= 500) {
      return 'Gemini service is temporarily busy (HTTP $statusCode). Please try again shortly.';
    }
    return rawMsg;
  }
}
