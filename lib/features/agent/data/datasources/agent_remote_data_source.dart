import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/gemini_response_model.dart';

abstract class AgentRemoteDataSource {
  /// Sends content payload, tool declarations, and optional system instructions to Gemini API.
  /// Returns a record containing the parsed [GeminiResponseModel] and the [usedModel] string.
  Future<({GeminiResponseModel model, String usedModel})> generateContent({
    required List<Map<String, dynamic>> contents,
    required List<Map<String, dynamic>> tools,
    String? systemInstruction,
    String modelName = 'gemini-flash-lite-latest',
  });
}

class AgentRemoteDataSourceImpl implements AgentRemoteDataSource {
  final Dio dio;

  static const String primaryModel = 'gemini-flash-lite-latest';
  static const String fallbackModel = 'gemini-3.5-flash-lite';

  AgentRemoteDataSourceImpl({required this.dio});

  @override
  Future<({GeminiResponseModel model, String usedModel})> generateContent({
    required List<Map<String, dynamic>> contents,
    required List<Map<String, dynamic>> tools,
    String? systemInstruction,
    String modelName = primaryModel,
  }) async {
    // Structure request body with stable content first to maximize Gemini implicit caching hits
    final Map<String, dynamic> requestBody = {};

    if (systemInstruction != null && systemInstruction.isNotEmpty) {
      requestBody['systemInstruction'] = {
        'parts': [
          {'text': systemInstruction}
        ],
      };
    }

    requestBody['tools'] = [
      {
        'functionDeclarations': tools,
      }
    ];

    requestBody['generationConfig'] = {
      'maxOutputTokens': 512,
    };

    requestBody['contents'] = contents;

    try {
      debugPrint(
        '[AgentRemoteDataSource] Sending POST to /v1beta/models/$modelName:generateContent (${contents.length} turns, ${tools.length} tools)',
      );

      final response = await dio.post(
        '/v1beta/models/$modelName:generateContent',
        data: requestBody,
      );

      if (response.statusCode == 200 && response.data != null) {
        final mapData = response.data as Map<String, dynamic>;
        final model = GeminiResponseModel.fromJson(mapData);

        // Parse usageMetadata and calculate implicit cache hit percentage
        if (mapData.containsKey('usageMetadata')) {
          final usage = mapData['usageMetadata'] as Map<String, dynamic>?;
          if (usage != null) {
            final promptTokens = (usage['promptTokenCount'] as num?)?.toInt() ?? 0;
            final cachedTokens = (usage['cachedContentTokenCount'] as num?)?.toInt() ?? 0;
            final candidateTokens = (usage['candidatesTokenCount'] as num?)?.toInt() ?? 0;
            final hitPct = promptTokens > 0 ? (cachedTokens / promptTokens) * 100 : 0.0;

            debugPrint(
              '[AgentRemoteDataSource] Tokens: $promptTokens total input, $cachedTokens cached (${hitPct.toStringAsFixed(1)}% cache hit), $candidateTokens candidate',
            );
          }
        }

        if (model.hasFunctionCall) {
          debugPrint(
            '[AgentRemoteDataSource] Model "$modelName" succeeded: functionCall -> "${model.functionCallName}" with args ${model.functionCallArgs}',
          );
        } else {
          debugPrint(
            '[AgentRemoteDataSource] Model "$modelName" succeeded: final text answer -> "${model.textAnswer}"',
          );
        }

        return (model: model, usedModel: modelName);
      } else {
        throw ServerException(
          message: 'Failed to receive response from Gemini API',
          statusCode: response.statusCode,
        );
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

      final parsedMsg = _parseGeminiApiError(statusCode, rawMsg);

      // Trigger single fallback ONLY on 429 rate limit when using the primary model
      if (statusCode == 429 && modelName == primaryModel) {
        debugPrint(
          '[AgentRemoteDataSource] HTTP 429 rate limit hit on "$primaryModel". Falling back to "$fallbackModel"...',
        );
        return generateContent(
          contents: contents,
          tools: tools,
          systemInstruction: systemInstruction,
          modelName: fallbackModel,
        );
      }

      debugPrint('[AgentRemoteDataSource] DioException [$statusCode] raw body: ${e.response?.data}');
      debugPrint('[AgentRemoteDataSource] DioException [$statusCode]: $parsedMsg');
      throw ServerException(message: parsedMsg, statusCode: statusCode);
    } catch (e) {
      debugPrint('[AgentRemoteDataSource] Exception: ${e.toString()}');
      if (e is ServerException) rethrow;
      throw ServerException(message: e.toString());
    }
  }

  /// Maps raw Gemini API error response and HTTP status codes into clear user-friendly guidance.
  static String _parseGeminiApiError(int? statusCode, String rawMsg) {
    if (statusCode == 429) {
      final retryMatch = RegExp(r'retry in ([0-9.]+[ms]*)').firstMatch(rawMsg);
      final retryTime = retryMatch != null ? ' (Please retry in ${retryMatch.group(1)})' : '';
      return 'Free-tier rate limit/quota reached for Gemini API$retryTime. Please wait a few seconds before retrying.';
    } else if (statusCode == 401 || statusCode == 403) {
      return 'Gemini API Key is invalid or unauthorized. Please check your GEMINI_API_KEY in .env.';
    } else if (statusCode == 404) {
      return 'Requested Gemini model is not supported or not found for this API key.';
    } else if (statusCode != null && statusCode >= 500) {
      return 'Gemini service is temporarily busy (HTTP $statusCode). Please try again shortly.';
    }
    return rawMsg;
  }
}
