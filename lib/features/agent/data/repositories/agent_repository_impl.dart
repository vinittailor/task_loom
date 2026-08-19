import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../notes/domain/usecases/get_relevant_chunks.dart';
import '../../domain/entities/agent_answer.dart';
import '../../domain/entities/agent_step.dart';
import '../../domain/entities/agent_update.dart';
import '../../domain/entities/pending_confirmation.dart';
import '../../domain/repositories/agent_repository.dart';
import '../datasources/add_days_tool.dart';
import '../datasources/agent_remote_data_source.dart';
import '../datasources/calculator_tool.dart';
import '../datasources/calendar_conflict_tool.dart';
import '../datasources/date_time_tool.dart';
import '../datasources/reminder_tool.dart';
import '../datasources/search_notes_tool.dart';

class AgentRepositoryImpl implements AgentRepository {
  final AgentRemoteDataSource remoteDataSource;
  final GetRelevantChunks getRelevantChunks;

  AgentRepositoryImpl({
    required this.remoteDataSource,
    required this.getRelevantChunks,
  });

  /// Formats the current device timestamp and timezone offset for Context Injection.
  static String _buildDynamicSystemInstruction() {
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final hours = offset.inHours.abs().toString().padLeft(2, '0');
    final mins = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final tzString = 'UTC$sign$hours:$mins';

    return '''
You are TaskLoom AI Agent.
Current device local date and time: ${now.toIso8601String()} (Timezone: $tzString).
When asked for date offset calculations or date math (e.g. '10 days from today', '15 days after date X', or finding future/past dates), ALWAYS use the 'addDaysToDate' tool instead of manually computing dates with the 'calculate' tool.
When asked to set or create a reminder, event, or schedule, always check for calendar conflicts first using checkCalendarConflicts before proposing to create a reminder. If a conflict exists at the requested time, observe the existing event details and suggest an alternative available time before creating the reminder.
''';
  }

  @override
  Stream<Either<Failure, AgentUpdate>> askAgent(
    String prompt, {
    required Future<bool> Function(PendingConfirmation pending)
        confirmSensitiveAction,
  }) async* {
    debugPrint('[AgentRepositoryImpl] Starting askAgent stream for prompt: "$prompt"');

    try {
      final tools = [
        DateTimeTool.declaration,
        AddDaysTool.declaration,
        CalculatorTool.declaration,
        ReminderTool.declaration,
        SearchNotesTool.declaration,
        CalendarConflictTool.declaration,
      ];

      final List<Map<String, dynamic>> contents = [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        }
      ];

      final List<AgentStep> steps = [];
      const maxIterations = 8;
      int iterations = 0;
      String activeModelName = AgentRemoteDataSourceImpl.primaryModel;
      final systemInstruction = _buildDynamicSystemInstruction();

      while (iterations < maxIterations) {
        iterations++;
        debugPrint('[AgentRepositoryImpl] --- Loop Iteration $iterations of $maxIterations (Model: $activeModelName) ---');

        final result = await remoteDataSource.generateContent(
          contents: contents,
          tools: tools,
          systemInstruction: systemInstruction,
          modelName: activeModelName,
        );

        final modelResponse = result.model;
        activeModelName = result.usedModel;

        if (modelResponse.hasFunctionCall) {
          final rawToolName = modelResponse.functionCallName ?? '';
          final toolName = rawToolName.contains(':') ? rawToolName.split(':').last : rawToolName;
          final args = modelResponse.functionCallArgs ?? {};

          Map<String, dynamic> responseContent = {};
          String stepSummary = '';

          if (toolName == ReminderTool.name) {
            final title = args['title'] as String? ?? 'Untitled Reminder';
            final dateTime = args['dateTime'] as String? ?? '';
            final notes = args['notes'] as String?;

            final pending = PendingConfirmation(
              toolName: toolName,
              args: args,
              description: 'Create reminder "$title" scheduled for $dateTime',
            );

            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: true). Arguments: $args');
            debugPrint('[AgentRepositoryImpl] Emitting AgentPendingConfirmationUpdate. Pausing loop for user approval...');

            yield Right(AgentPendingConfirmationUpdate(pending));

            final isApproved = await confirmSensitiveAction(pending);

            if (isApproved) {
              debugPrint('[AgentRepositoryImpl] User response received -> APPROVED');
              debugPrint('[AgentRepositoryImpl] User approved sensitive action. Executing ReminderTool.execute()...');

              final toolResult = await ReminderTool.execute(
                title: title,
                dateTime: dateTime,
                notes: notes,
              );

              responseContent = {
                'result': toolResult,
                'status': 'executed',
              };
              stepSummary = 'Scheduled reminder "$title" for $dateTime';
            } else {
              debugPrint('[AgentRepositoryImpl] User response received -> DECLINED');
              debugPrint('[AgentRepositoryImpl] User declined sensitive action. Skipping tool execution and sending decline turn to Gemini...');

              responseContent = {
                'result': 'User declined this action.',
                'status': 'declined',
              };
              stepSummary = 'User declined creating reminder "$title"';
            }
          } else if (toolName == CalendarConflictTool.name) {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: false). Arguments: $args');
            yield Right(AgentToolCallingUpdate(toolName));
            final dateTime = args['dateTime'] as String? ?? '';
            final duration = (args['durationMinutes'] as num?)?.toInt() ?? 60;
            final conflictResult = await CalendarConflictTool.execute(
              dateTime: dateTime,
              durationMinutes: duration,
            );
            responseContent = {'result': conflictResult};
            stepSummary = 'Checked calendar conflicts for $dateTime';
          } else if (toolName == AddDaysTool.name) {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: false). Arguments: $args');
            yield Right(AgentToolCallingUpdate(toolName));
            final days = (args['days'] as num?)?.toInt() ?? 0;
            final baseDate = args['baseDate'] as String?;
            final addDaysResult = AddDaysTool.execute(
              days: days,
              baseDate: baseDate,
            );
            responseContent = {'result': addDaysResult};
            stepSummary = 'Calculated $days days offset from "$baseDate"';
          } else if (toolName == SearchNotesTool.name) {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: false). Arguments: $args');
            yield Right(AgentToolCallingUpdate(toolName));
            final query = args['query'] as String? ?? '';
            final notesResult = await SearchNotesTool.execute(
              getRelevantChunks,
              query,
            );
            responseContent = {'result': notesResult};
            stepSummary = 'Searched notes for "$query"';
          } else if (toolName == DateTimeTool.name) {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: false). Arguments: $args');
            yield Right(AgentToolCallingUpdate(toolName));
            final dateTimeResult = DateTimeTool.execute();
            responseContent = {'currentDateTime': dateTimeResult};
            stepSummary = 'Fetched device time: $dateTimeResult';
          } else if (toolName == CalculatorTool.name) {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: false). Arguments: $args');
            yield Right(AgentToolCallingUpdate(toolName));
            final expression = args['expression'] as String? ?? '';
            final calcResult = CalculatorTool.execute(expression);
            responseContent = {'result': calcResult};
            stepSummary = 'Calculated "$expression" = $calcResult';
          } else {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (unknown). Arguments: $args');
            yield Right(AgentToolCallingUpdate(toolName));
            responseContent = {'result': 'Unknown tool called'};
            stepSummary = 'Executed tool: $toolName';
          }

          steps.add(AgentStep(toolName: toolName, resultSummary: stepSummary));

          // Append exact model functionCall part from Gemini
          final fcPart = modelResponse.functionCallPart;
          contents.add({
            'role': 'model',
            'parts': [
              fcPart ?? {
                'functionCall': {
                  'name': rawToolName,
                  'args': args,
                }
              }
            ],
          });

          // Append function response turn with role 'user' matching rawToolName
          contents.add({
            'role': 'user',
            'parts': [
              {
                'functionResponse': {
                  'name': rawToolName,
                  'response': responseContent,
                }
              }
            ],
          });
        } else if (modelResponse.textAnswer != null) {
          final text = modelResponse.textAnswer!;
          debugPrint('[AgentRepositoryImpl] Final answer reached after $iterations iteration(s). Total steps: ${steps.length}');

          final answer = AgentAnswer(text: text, steps: steps);
          yield Right(AgentAnswerUpdate(answer));
          return;
        } else {
          yield Left(const ServerFailure(message: 'Empty response from Gemini API'));
          return;
        }
      }

      yield Left(const ServerFailure(
        message: 'Agent exceeded maximum allowed tool call iterations (8).',
      ));
    } on ServerException catch (e) {
      debugPrint('[AgentRepositoryImpl] ServerFailure caught: ${e.message}');
      yield Left(ServerFailure(message: e.message));
    } catch (e) {
      debugPrint('[AgentRepositoryImpl] Unexpected error caught: ${e.toString()}');
      yield Left(ServerFailure(message: 'Unexpected error: ${e.toString()}'));
    }
  }
}
