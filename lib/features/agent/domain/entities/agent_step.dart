import 'package:equatable/equatable.dart';

/// Pure domain entity representing a single executed tool step in a multi-step goal execution.
class AgentStep extends Equatable {
  final String toolName;
  final String resultSummary;

  const AgentStep({
    required this.toolName,
    required this.resultSummary,
  });

  @override
  List<Object?> get props => [toolName, resultSummary];
}
