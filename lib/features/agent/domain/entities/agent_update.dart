import 'package:equatable/equatable.dart';
import 'agent_answer.dart';
import 'pending_confirmation.dart';

/// Sealed hierarchy representing stream updates emitted during multi-step goal execution.
abstract class AgentUpdate extends Equatable {
  const AgentUpdate();

  @override
  List<Object?> get props => [];
}

/// Emitted when a non-sensitive tool is about to be executed.
class AgentToolCallingUpdate extends AgentUpdate {
  final String toolName;

  const AgentToolCallingUpdate(this.toolName);

  @override
  List<Object?> get props => [toolName];
}

/// Emitted when a sensitive tool is about to execute and requires user approval.
class AgentPendingConfirmationUpdate extends AgentUpdate {
  final PendingConfirmation pending;

  const AgentPendingConfirmationUpdate(this.pending);

  @override
  List<Object?> get props => [pending];
}

/// Emitted when the agent loop completes with a final answer.
class AgentAnswerUpdate extends AgentUpdate {
  final AgentAnswer answer;

  const AgentAnswerUpdate(this.answer);

  @override
  List<Object?> get props => [answer];
}
