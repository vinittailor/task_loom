import 'package:equatable/equatable.dart';

abstract class AgentEvent extends Equatable {
  const AgentEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the user enters and submits a prompt to the AI agent.
class AgentPromptSubmitted extends AgentEvent {
  final String prompt;

  const AgentPromptSubmitted(this.prompt);

  @override
  List<Object?> get props => [prompt];
}

/// Dispatched when the user approves a pending sensitive action.
class AgentActionConfirmed extends AgentEvent {}

/// Dispatched when the user declines a pending sensitive action.
class AgentActionDenied extends AgentEvent {}
