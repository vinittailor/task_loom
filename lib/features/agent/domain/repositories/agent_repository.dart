import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/agent_update.dart';
import '../entities/pending_confirmation.dart';

/// Domain contract for Agent repository operations.
abstract class AgentRepository {
  /// Submits a prompt to the Agent, running a multi-step tool loop as a stream.
  /// Pauses before sensitive actions using [confirmSensitiveAction].
  Stream<Either<Failure, AgentUpdate>> askAgent(
    String prompt, {
    required Future<bool> Function(PendingConfirmation pending) confirmSensitiveAction,
  });
}
