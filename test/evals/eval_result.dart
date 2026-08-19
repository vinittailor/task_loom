class EvalResult {
  final String caseId;
  final bool passed;
  final List<String> actualToolsCalled;
  final bool confirmationTriggered;
  final String actualAnswer;
  final List<String> failureReasons;
  final String? judgeVerdict;
  final String? judgeExplanation;

  const EvalResult({
    required this.caseId,
    required this.passed,
    required this.actualToolsCalled,
    required this.confirmationTriggered,
    required this.actualAnswer,
    required this.failureReasons,
    this.judgeVerdict,
    this.judgeExplanation,
  });

  @override
  String toString() {
    final status = passed ? 'PASSED' : 'FAILED';
    final reasons = failureReasons.isEmpty ? '' : ' (${failureReasons.join(' | ')})';
    final judge = judgeVerdict != null ? ' [Judge: $judgeVerdict]' : '';
    return '[$caseId] $status$judge$reasons';
  }
}
