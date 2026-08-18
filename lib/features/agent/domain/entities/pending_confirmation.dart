import 'package:equatable/equatable.dart';

/// Represents a sensitive action awaiting explicit user confirmation.
class PendingConfirmation extends Equatable {
  final String toolName;
  final Map<String, dynamic> args;
  final String description;

  const PendingConfirmation({
    required this.toolName,
    required this.args,
    required this.description,
  });

  @override
  List<Object?> get props => [toolName, args, description];
}
