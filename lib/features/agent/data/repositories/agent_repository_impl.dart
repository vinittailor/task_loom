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
      const maxIterations = 5;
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

        // Cache active model choice for remaining iterations in this request stream
        activeModelName = result.usedModel;
        final response = result.model;

        if (response.hasFunctionCall) {
          final toolName = response.functionCallName ?? 'unknown_tool';
          final args = response.functionCallArgs ?? {};

          Map<String, dynamic> responseContent = {};
          String stepSummary = '';

          if (toolName == ReminderTool.name) {
            debugPrint('[AgentRepositoryImpl] Tool "$toolName" requested (isSensitive: true). Arguments: $args');

            final title = args['title'] as String? ?? 'Reminder';
            final dateTime = args['dateTime'] as String? ?? '';
            final notes = args['notes'] as String?;

            final pending = PendingConfirmation(
              toolName: toolName,
              args: args,
              description: "Create a reminder: '$title' on $dateTime",
            );

            debugPrint('[AgentRepositoryImpl] Emitting AgentPendingConfirmationUpdate. Pausing loop for user approval...');
            yield Right(AgentPendingConfirmationUpdate(pending));

            final approved = await confirmSensitiveAction(pending);
            debugPrint('[AgentRepositoryImpl] User response received -> ${approved ? "APPROVED" : "DECLINED"}');

            if (approved) {
              debugPrint('[AgentRepositoryImpl] User approved sensitive action. Executing ReminderTool.execute()...');
              yield Right(AgentToolCallingUpdate(toolName));
              final result = await ReminderTool.execute(
                title: title,
                dateTime: dateTime,
                notes: notes,
              );
              responseContent = {'result': result, 'status': 'success'};
              stepSummary = 'User approved. Reminder created: "$title"';
            } else {
              debugPrint('[AgentRepositoryImpl] User declined sensitive action. Skipping tool execution and sending decline turn to Gemini...');
              yield Right(AgentToolCallingUpdate(toolName));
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
            responseContent = {'result': 'Tool executed.'};
            stepSummary = 'Tool "$toolName" executed';
          }

          steps.add(AgentStep(toolName: toolName, resultSummary: stepSummary));

          contents.add({
            'role': 'model',
            'parts': [
              response.functionCallPart ??
                  {
                    'functionCall': {
                      'name': toolName,
                      'args': args,
                    }
                  }
            ],
          });

          contents.add({
            'role': 'user',
            'parts': [
              {
                'functionResponse': {
                  'name': toolName,
                  'response': responseContent,
                }
              }
            ],
          });
        } else {
          final text = response.textAnswer ??
              'Agent finished execution without text output.';
          debugPrint('[AgentRepositoryImpl] Final answer reached after $iterations iteration(s). Total steps: ${steps.length}');
          yield Right(AgentAnswerUpdate(AgentAnswer(text: text, steps: steps)));
          return;
        }
      }

      debugPrint('[AgentRepositoryImpl] ERROR: Exceeded maximum allowed iterations (5).');
      yield const Left(
        ServerFailure(
          message: 'Agent exceeded maximum allowed tool call iterations (5).',
        ),
      );
    } on PermissionException catch (e) {
      debugPrint('[AgentRepositoryImpl] PermissionFailure caught: ${e.message}');
      yield Left(PermissionFailure(e.message));
    } on ServerException catch (e) {
      debugPrint('[AgentRepositoryImpl] ServerFailure caught: ${e.message}');
      yield Left(ServerFailure(message: e.message, statusCode: e.statusCode));
    } catch (e) {
      debugPrint('[AgentRepositoryImpl] Unexpected error caught: ${e.toString()}');
      yield Left(ServerFailure(message: e.toString()));
    }
  }
}
