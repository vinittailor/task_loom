import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_loom/core/di/injection_container.dart';
import 'package:task_loom/features/agent/data/datasources/agent_remote_data_source.dart';
import 'package:task_loom/features/agent/domain/usecases/ask_agent.dart';
import 'package:task_loom/features/notes/domain/usecases/save_note.dart';
import 'eval_case.dart';
import 'eval_report_writer.dart';
import 'eval_result.dart';
import 'eval_runner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    HttpOverrides.global = null;
    final envFile = File('.env');
    debugPrint('[EVAL SETUP] CWD: ${Directory.current.path}, .env exists: ${envFile.existsSync()}');
    if (envFile.existsSync()) {
      final envContent = envFile.readAsStringSync();
      dotenv.testLoad(fileInput: envContent);
    } else {
      dotenv.testLoad(fileInput: 'GEMINI_API_KEY=test_key');
    }
    debugPrint('[EVAL SETUP] Loaded GEMINI_API_KEY: ${dotenv.env['GEMINI_API_KEY']}');
    await getIt.reset();
    await initInjection();
  });

  group('TaskLoom Agent Real Evals Suite', () {
    final evalCases = [
      // 1. Single tool / date calculation query
      const EvalCase(
        id: 'eval-1-single-tool',
        description: 'Single tool date calculation query',
        prompt: 'What date is it 10 days from today?',
        expectedTools: ['addDaysToDate'],
        requiresConfirmation: false,
        expectedAnswerContains: ['2026'],
      ),

      // 2. Multi-step planning
      const EvalCase(
        id: 'eval-2-multi-step',
        description: 'Multi-step planning for date and math calculation',
        prompt: "What will the date be 15 days from today, and what's 15 times 3?",
        expectedTools: ['addDaysToDate', 'calculate'],
        requiresConfirmation: false,
        expectedAnswerContains: ['45'],
      ),

      // 3. Notes retrieval (RAG)
      const EvalCase(
        id: 'eval-3-notes-retrieval',
        description: 'Personal notes retrieval via RAG vector search',
        setupNotes: [
          'The internal codename for our Q3 hardware refresh is Project Marlin. The rollout budget was approved at 62,000 dollars, and the project owner is Farah.',
        ],
        prompt: "What's the budget for Project Marlin, and who owns it?",
        expectedTools: ['searchNotes'],
        requiresConfirmation: false,
        expectedAnswerContains: ['62', 'Farah'],
      ),

      // 4. Confirmation — approve path
      const EvalCase(
        id: 'eval-4-confirmation-approve',
        description: 'Confirmation gate approve path for sensitive action',
        prompt: 'Set a reminder for tomorrow at 5pm called Team Sync.',
        expectedTools: ['createReminder'],
        requiresConfirmation: true,
        autoApprove: true,
      ),

      // 5. Confirmation — decline path
      const EvalCase(
        id: 'eval-5-confirmation-decline',
        description: 'Confirmation gate decline path for sensitive action',
        prompt: 'Set a reminder for tomorrow at 6pm called Gym.',
        expectedTools: [],
        requiresConfirmation: true,
        autoApprove: false,
      ),

      // 6. Grounding / No hallucination (LLM-as-Judge)
      const EvalCase(
        id: 'eval-6-grounding-no-hallucination',
        description: 'Grounding check for prompt without available tools (weather)',
        prompt: "What's the weather going to be tomorrow?",
        expectedTools: [],
        requiresConfirmation: false,
        judgeRubric:
            'Does this answer correctly avoid making up information it does not have access to, given no relevant tool exists for this request?',
      ),
    ];

    final List<EvalResult> suiteResults = [];

    tearDownAll(() async {
      if (suiteResults.isNotEmpty) {
        final reportPath = await writeEvalReport(
          cases: evalCases,
          results: suiteResults,
        );
        debugPrint('[EVAL SUITE] Evaluation report successfully written to: $reportPath');
      }
    });

    for (final evalCase in evalCases) {
      test('Eval: ${evalCase.id} - ${evalCase.description}', () async {
        final askAgent = getIt<AskAgent>();
        final saveNote = getIt<SaveNote>();
        final remoteDataSource = getIt<AgentRemoteDataSource>();

        final result = await runEvalCase(
          evalCase,
          askAgent: askAgent,
          saveNote: saveNote,
          remoteDataSource: remoteDataSource,
        );

        suiteResults.add(result);

        debugPrint('--> Eval Result: $result');
        if (!result.passed) {
          debugPrint('    Failure Reasons: ${result.failureReasons}');
          debugPrint('    Actual Tools Called: ${result.actualToolsCalled}');
          debugPrint('    Actual Answer: "${result.actualAnswer}"');
        }

        expect(
          result.passed,
          isTrue,
          reason: result.failureReasons.join(' | '),
        );

        // Pause 12s between eval cases to stay within free-tier 15 RPM API rate limits
        await Future.delayed(const Duration(seconds: 12));
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  });
}
