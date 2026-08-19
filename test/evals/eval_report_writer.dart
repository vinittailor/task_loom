import 'dart:io';
import 'package:flutter/foundation.dart';
import 'eval_result.dart';
import 'eval_case.dart';

/// Writes markdown eval summary reports to test/evals/results/ and prints summary to console.
Future<String> writeEvalReport({
  required List<EvalCase> cases,
  required List<EvalResult> results,
}) async {
  final now = DateTime.now();
  final timestampStr =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_'
      '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';

  final passedCount = results.where((r) => r.passed).length;
  final failedCount = results.length - passedCount;
  final passPercentage = results.isNotEmpty ? (passedCount / results.length * 100).toStringAsFixed(1) : '0.0';

  final buffer = StringBuffer();
  buffer.writeln('# TaskLoom AI Agent Evaluation Report 📊');
  buffer.writeln();
  buffer.writeln('- **Generated At**: `${now.toIso8601String()}`');
  buffer.writeln('- **Total Scenarios**: `${results.length}`');
  buffer.writeln('- **Passed**: `$passedCount` | **Failed**: `$failedCount` (`$passPercentage%` pass rate)');
  buffer.writeln();
  buffer.writeln('## Summary Table');
  buffer.writeln();
  buffer.writeln('| Case ID | Description | Status | Tools Called | Confirmation | Judge |');
  buffer.writeln('| :--- | :--- | :---: | :--- | :---: | :---: |');

  final resultsMap = {for (final r in results) r.caseId: r};

  for (final evalCase in cases) {
    final res = resultsMap[evalCase.id];
    final status = res?.passed == true ? '✅ PASS' : '❌ FAIL';
    final tools = res?.actualToolsCalled.join(', ') ?? '-';
    final conf = res?.confirmationTriggered == true ? 'Yes' : 'No';
    final judge = res?.judgeVerdict ?? 'N/A';

    buffer.writeln('| `${evalCase.id}` | ${evalCase.description} | $status | `$tools` | $conf | $judge |');
  }

  buffer.writeln();
  buffer.writeln('## Detailed Case Results');
  buffer.writeln();

  for (final evalCase in cases) {
    final res = resultsMap[evalCase.id];
    buffer.writeln('### `${evalCase.id}`: ${evalCase.description}');
    buffer.writeln('- **Prompt**: "${evalCase.prompt}"');
    buffer.writeln('- **Status**: ${res?.passed == true ? "PASSED" : "FAILED"}');
    buffer.writeln('- **Actual Tools Called**: `${res?.actualToolsCalled ?? []}`');
    buffer.writeln('- **Confirmation Triggered**: `${res?.confirmationTriggered}`');
    buffer.writeln('- **Actual Answer**: "${res?.actualAnswer}"');

    if (res?.judgeVerdict != null) {
      buffer.writeln('- **LLM Judge Verdict**: `${res?.judgeVerdict}`');
      buffer.writeln('- **LLM Judge Explanation**: "${res?.judgeExplanation}"');
    }

    if (res != null && res.failureReasons.isNotEmpty) {
      buffer.writeln('- **Failure Reasons**:');
      for (final reason in res.failureReasons) {
        buffer.writeln('  - ⚠️ $reason');
      }
    }

    buffer.writeln();
  }

  // Ensure results directory exists
  final resultsDir = Directory('test/evals/results');
  if (!resultsDir.existsSync()) {
    resultsDir.createSync(recursive: true);
  }

  final reportFilePath = 'test/evals/results/eval_report_$timestampStr.md';
  final latestFilePath = 'test/evals/results/latest_report.md';

  File(reportFilePath).writeAsStringSync(buffer.toString());
  File(latestFilePath).writeAsStringSync(buffer.toString());

  // Console output summary
  debugPrint('====================================================');
  debugPrint('      TASKLOOM EVALUATION SUITE SUMMARY REPORT');
  debugPrint('====================================================');
  debugPrint('Total Scenarios: ${results.length} | Passed: $passedCount | Failed: $failedCount ($passPercentage%)');
  for (final res in results) {
    final icon = res.passed ? '✅' : '❌';
    final judge = res.judgeVerdict != null ? ' [Judge: ${res.judgeVerdict}]' : '';
    debugPrint('$icon ${res.caseId}$judge');
    if (!res.passed) {
      for (final r in res.failureReasons) {
        debugPrint('   -> $r');
      }
    }
  }
  debugPrint('Report saved to: $reportFilePath');
  debugPrint('====================================================');

  return reportFilePath;
}
