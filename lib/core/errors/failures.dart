import 'package:equatable/equatable.dart';

/// Base Failure class for Clean Architecture functional error handling.
abstract class Failure extends Equatable {
  final String message;

  const Failure([this.message = 'An unexpected error occurred.']);

  @override
  List<Object?> get props => [message];
}

/// Returned when server or API communication fails.
class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure({
    String message = 'Server failure occurred.',
    this.statusCode,
  }) : super(message);

  @override
  List<Object?> get props => [message, statusCode];
}

/// Returned when local database or cache operations fail.
class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache failure occurred.']);
}

/// Returned when network connectivity is unavailable or times out.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Network failure occurred.']);
}

/// Returned when permissions (calendar, notifications, system) are denied.
class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Permission failure occurred.']);
}
