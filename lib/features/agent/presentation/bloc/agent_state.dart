import 'package:equatable/equatable.dart';
import '../../domain/entities/agent_answer.dart';
import '../../domain/entities/pending_confirmation.dart';

abstract class AgentState extends Equatable {
  const AgentState();

  @override
  List<Object?> get props => [];
}

class AgentInitial extends AgentState {}

class AgentLoading extends AgentState {}

/// Intermediate state emitted when a non-sensitive tool is about to execute.
class AgentToolCalling extends AgentState {
  final String toolName;

  const AgentToolCalling(this.toolName);

  @override
  List<Object?> get props => [toolName];
}

/// Intermediate state emitted when a sensitive action requires user approval.
class AgentAwaitingConfirmation extends AgentState {
  final PendingConfirmation pending;

  const AgentAwaitingConfirmation(this.pending);

  @override
  List<Object?> get props => [pending];
}

class AgentAnswered extends AgentState {
  final AgentAnswer answer;

  const AgentAnswered(this.answer);

  @override
  List<Object?> get props => [answer];
}

class AgentError extends AgentState {
  final String message;

  const AgentError(this.message);

  @override
  List<Object?> get props => [message];
}
