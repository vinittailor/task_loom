import 'package:flutter/foundation.dart';
import 'package:task_loom/features/agent/data/datasources/agent_remote_data_source.dart';

/// Qualitative grading verdict returned by Gemini LLM judge.
class JudgeVerdict {
  final bool passed;
  final String verdictString;
  final String explanation;

  const JudgeVerdict({
    required this.passed,
    required this.verdictString,
    required this.explanation,
  });
}

/// Evaluates the agent's [actualAnswer] for a given [prompt] against a qualitative [rubric].
Future<JudgeVerdict> evaluateWithLlmJudge({
  required String prompt,
  required String actualAnswer,
  required String rubric,
  required AgentRemoteDataSource remoteDataSource,
}) async {
  debugPrint('[LLM Judge] Evaluating answer for prompt: "$prompt"');

  final judgePrompt = '''
You are an expert AI Evaluation Judge.
Evaluate whether the Agent Response satisfies the Grading Rubric for the User Prompt.

User Prompt: "$prompt"
Agent Response: "$actualAnswer"
Grading Rubric: "$rubric"

Instructions:
Respond with exactly "PASS" or "FAIL" on the first line.
On the second line, provide a one-sentence explanation for your decision.
''';

  final contents = [
    {
      'role': 'user',
      'parts': [
        {'text': judgePrompt}
      ],
    }
  ];

  try {
    final result = await remoteDataSource.generateContent(
      contents: contents,
      tools: [],
      systemInstruction: 'You are an objective AI evaluation judge. Respond strictly with PASS or FAIL on line 1.',
    );

    final text = result.model.textAnswer?.trim() ?? 'FAIL\nNo response received from judge.';
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    final firstLine = lines.isNotEmpty ? lines.first.toUpperCase() : 'FAIL';
    final explanation = lines.length > 1 ? lines.sublist(1).join(' ') : text;

    final passed = firstLine.startsWith('PASS');
    final verdictString = passed ? 'PASS' : 'FAIL';

    debugPrint('[LLM Judge] Verdict: $verdictString | Explanation: $explanation');

    return JudgeVerdict(
      passed: passed,
      verdictString: verdictString,
      explanation: explanation,
    );
  } catch (e) {
    debugPrint('[LLM Judge] Exception during evaluation: $e');
    return JudgeVerdict(
      passed: false,
      verdictString: 'ERROR',
      explanation: 'Judge evaluation failed with exception: ${e.toString()}',
    );
  }
}
