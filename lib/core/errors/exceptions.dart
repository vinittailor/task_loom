/// Base exception class for data layer errors.
abstract class AppException implements Exception {
  final String message;

  const AppException([this.message = 'An unexpected exception occurred.']);

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when server communication or API returns error response.
class ServerException extends AppException {
  final int? statusCode;

  const ServerException({
    String message = 'Server exception occurred.',
    this.statusCode,
  }) : super(message);
}

/// Thrown when local database or storage operation fails.
class CacheException extends AppException {
  const CacheException([super.message = 'Cache exception occurred.']);
}

/// Thrown when device has no connectivity or network call times out.
class NetworkException extends AppException {
  const NetworkException([super.message = 'Network exception occurred.']);
}

/// Thrown when device system permission is missing or denied.
class PermissionException extends AppException {
  const PermissionException([super.message = 'Permission exception occurred.']);
}
