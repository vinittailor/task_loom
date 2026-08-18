import 'package:dio/dio.dart';
import 'api_key_interceptor.dart';

/// Provides a central factory for configuring Dio HTTP client.
class DioClient {
  static Dio createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://generativelanguage.googleapis.com',
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(ApiKeyInterceptor());

    return dio;
  }
}
