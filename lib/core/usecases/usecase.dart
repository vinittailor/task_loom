import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../errors/failures.dart';

/// Base abstract class for all domain use cases in Clean Architecture.
/// Every standard use case returns [Future<Either<Failure, T>>].
abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

/// Abstract class for streaming domain use cases returning [Stream<Either<Failure, T>>].
abstract class UseCaseStream<T, Params> {
  Stream<Either<Failure, T>> call(Params params);
}

/// Helper class for UseCases that do not require any input parameters.
class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
