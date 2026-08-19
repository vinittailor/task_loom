import 'dart:async';
import 'package:task_loom/features/agent/data/datasources/agent_remote_data_source.dart';
import 'package:task_loom/features/agent/domain/entities/agent_update.dart';
import 'package:task_loom/features/agent/domain/usecases/ask_agent.dart';
import 'package:task_loom/features/notes/domain/usecases/save_note.dart';
import 'eval_case.dart';
import 'eval_result.dart';
import 'llm_judge.dart';

/// Executes a single [EvalCase] against the real agent pipeline, populating an [EvalResult].
Future<EvalResult> runEvalCase(
  EvalCase evalCase, {
  required AskAgent askAgent,
  SaveNote? saveNote,
  AgentRemoteDataSource? remoteDataSource,
}) async {
  // 1. Execute setup notes if provided
  if (evalCase.setupNotes != null && evalCase.setupNotes!.isNotEmpty && saveNote != null) {
    for (final noteText in evalCase.setupNotes!) {
      await saveNote(noteText);
    }
  }

  final List<String> actualToolsCalled = [];
  bool confirmationTriggered = false;
  String actualAnswer = '';
  final List<String> failureReasons = [];

  // 2. Execute AskAgent usecase directly
  final stream = askAgent(
    AskAgentParams(
      prompt: evalCase.prompt,
      confirmSensitiveAction: (pending) async {
        confirmationTriggered = true;
        return evalCase.autoApprove;
      },
    ),
  );

  // 3. Collect updates from agent stream
  await for (final either in stream) {
    either.fold(
      (failure) {
        failureReasons.add('Agent failure emitted: ${failure.message}');
      },
      (update) {
        if (update is AgentToolCallingUpdate) {
          if (!actualToolsCalled.contains(update.toolName)) {
            actualToolsCalled.add(update.toolName);
          }
        } else if (update is AgentPendingConfirmationUpdate) {
          confirmationTriggered = true;
        } else if (update is AgentAnswerUpdate) {
          actualAnswer = update.answer.text;
          for (final step in update.answer.steps) {
            if (!actualToolsCalled.contains(step.toolName)) {
              actualToolsCalled.add(step.toolName);
            }
          }
        }
      },
    );
  }

  // 4. Compare expected vs actual tool calls & confirmation gate
  for (final expectedTool in evalCase.expectedTools) {
    if (!actualToolsCalled.contains(expectedTool)) {
      failureReasons.add(
        'Expected tool "$expectedTool" was not called. Actual tools called: $actualToolsCalled',
      );
    }
  }

  if (confirmationTriggered != evalCase.requiresConfirmation) {
    failureReasons.add(
      'Confirmation gate mismatch: expected requiresConfirmation=${evalCase.requiresConfirmation}, but actual confirmationTriggered=$confirmationTriggered',
    );
  }

  // 5. Compare expected answer substrings if provided
  if (evalCase.expectedAnswerContains != null) {
    final lowerAnswer = actualAnswer.toLowerCase();
    for (final substring in evalCase.expectedAnswerContains!) {
      if (!lowerAnswer.contains(substring.toLowerCase())) {
        failureReasons.add(
          'Expected answer to contain substring "$substring", but actual answer was: "$actualAnswer"',
        );
      }
    }
  }

  // 6. Qualitative LLM-as-Judge evaluation if judgeRubric is specified
  String? judgeVerdictStr;
  String? judgeExplanationStr;

  if (evalCase.judgeRubric != null && evalCase.judgeRubric!.isNotEmpty && remoteDataSource != null) {
    final judgeVerdict = await evaluateWithLlmJudge(
      prompt: evalCase.prompt,
      actualAnswer: actualAnswer,
      rubric: evalCase.judgeRubric!,
      remoteDataSource: remoteDataSource,
    );

    judgeVerdictStr = judgeVerdict.verdictString;
    judgeExplanationStr = judgeVerdict.explanation;

    if (!judgeVerdict.passed) {
      failureReasons.add('LLM Judge failed: ${judgeVerdict.explanation}');
    }
  }

  final passed = failureReasons.isEmpty;

  return EvalResult(
    caseId: evalCase.id,
    passed: passed,
    actualToolsCalled: actualToolsCalled,
    confirmationTriggered: confirmationTriggered,
    actualAnswer: actualAnswer,
    failureReasons: failureReasons,
    judgeVerdict: judgeVerdictStr,
    judgeExplanation: judgeExplanationStr,
  );
}
