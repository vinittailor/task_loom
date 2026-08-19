class EvalCase {
  final String id;
  final String description;
  final String prompt;
  final List<String>? setupNotes;
  final List<String> expectedTools;
  final bool requiresConfirmation;
  final bool autoApprove;
  final List<String>? expectedAnswerContains;
  final String? judgeRubric;

  const EvalCase({
    required this.id,
    required this.description,
    required this.prompt,
    this.setupNotes,
    this.expectedTools = const [],
    this.requiresConfirmation = false,
    this.autoApprove = true,
    this.expectedAnswerContains,
    this.judgeRubric,
  });
}
