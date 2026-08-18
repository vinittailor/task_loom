import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/agent_update.dart';
import '../entities/pending_confirmation.dart';
import '../repositories/agent_repository.dart';

/// Parameter object for [AskAgent] stream use case.
class AskAgentParams extends Equatable {
  final String prompt;
  final Future<bool> Function(PendingConfirmation pending) confirmSensitiveAction;

  const AskAgentParams({
    required this.prompt,
    required this.confirmSensitiveAction,
  });

  @override
  List<Object?> get props => [prompt];
}

/// Domain use case handling multi-step prompt execution and streaming updates.
class AskAgent extends UseCaseStream<AgentUpdate, AskAgentParams> {
  final AgentRepository repository;

  AskAgent(this.repository);

  @override
  Stream<Either<Failure, AgentUpdate>> call(AskAgentParams params) {
    return repository.askAgent(
      params.prompt,
      confirmSensitiveAction: params.confirmSensitiveAction,
    );
  }
}
