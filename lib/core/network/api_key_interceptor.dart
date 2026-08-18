import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Interceptor that retrieves the Gemini API key from `.env` via `flutter_dotenv`
/// and automatically attaches it to outgoing HTTP requests.
class ApiKeyInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey != null && apiKey.isNotEmpty) {
      options.headers['x-goog-api-key'] = apiKey;
      options.queryParameters['key'] = apiKey;
      debugPrint('[ApiKeyInterceptor] Outgoing request to ${options.path} (x-goog-api-key attached: ***)');
    } else {
      debugPrint('[ApiKeyInterceptor] WARNING: GEMINI_API_KEY is missing or empty in .env');
    }
    super.onRequest(options, handler);
  }
}
