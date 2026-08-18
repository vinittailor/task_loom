import 'package:equatable/equatable.dart';
import 'agent_step.dart';

/// Pure domain entity representing the final response from the AI Agent,
/// including the sequence of intermediate tool execution steps.
class AgentAnswer extends Equatable {
  final String text;
  final List<AgentStep> steps;

  const AgentAnswer({
    required this.text,
    this.steps = const [],
  });

  @override
  List<Object?> get props => [text, steps];
}
