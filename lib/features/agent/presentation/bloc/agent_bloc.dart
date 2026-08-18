import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/agent_update.dart';
import '../../domain/entities/pending_confirmation.dart';
import '../../domain/usecases/ask_agent.dart';
import 'agent_event.dart';
import 'agent_state.dart';

class AgentBloc extends Bloc<AgentEvent, AgentState> {
  final AskAgent askAgent;
  Completer<bool>? _confirmationCompleter;

  AgentBloc({required this.askAgent}) : super(AgentInitial()) {
    on<AgentPromptSubmitted>(_onPromptSubmitted);
    on<AgentActionConfirmed>(_onActionConfirmed);
    on<AgentActionDenied>(_onActionDenied);
  }

  Future<void> _onPromptSubmitted(
    AgentPromptSubmitted event,
    Emitter<AgentState> emit,
  ) async {
    debugPrint('[AgentBloc] Received event: AgentPromptSubmitted("${event.prompt}")');
    final prompt = event.prompt.trim();
    if (prompt.isEmpty) return;

    debugPrint('[AgentBloc] Emitting state: AgentLoading()');
    emit(AgentLoading());

    final stream = askAgent(
      AskAgentParams(
        prompt: prompt,
        confirmSensitiveAction: _handleConfirmSensitiveAction,
      ),
    );

    await emit.forEach(
      stream,
      onData: (either) {
        return either.fold(
          (failure) {
            final state = AgentError(failure.message);
            debugPrint('[AgentBloc] Stream emitted failure. Emitting state: $state');
            return state;
          },
          (update) {
            if (update is AgentToolCallingUpdate) {
              final state = AgentToolCalling(update.toolName);
              debugPrint('[AgentBloc] Stream update -> Emitting state: AgentToolCalling("${update.toolName}")');
              return state;
            } else if (update is AgentPendingConfirmationUpdate) {
              final state = AgentAwaitingConfirmation(update.pending);
              debugPrint('[AgentBloc] Stream update -> Emitting state: AgentAwaitingConfirmation("${update.pending.toolName}")');
              return state;
            } else if (update is AgentAnswerUpdate) {
              final state = AgentAnswered(update.answer);
              debugPrint('[AgentBloc] Stream update -> Emitting state: AgentAnswered (steps: ${update.answer.steps.length})');
              return state;
            } else {
              return AgentInitial();
            }
          },
        );
      },
      onError: (error, stackTrace) {
        final state = AgentError(error.toString());
        debugPrint('[AgentBloc] Stream error caught. Emitting state: $state');
        return state;
      },
    );
  }

  Future<bool> _handleConfirmSensitiveAction(PendingConfirmation pending) {
    debugPrint('[AgentBloc] Sensitive action confirmation requested for "${pending.toolName}". Creating Completer<bool>...');
    _confirmationCompleter = Completer<bool>();
    return _confirmationCompleter!.future;
  }

  void _onActionConfirmed(
    AgentActionConfirmed event,
    Emitter<AgentState> emit,
  ) {
    debugPrint('[AgentBloc] Received event: AgentActionConfirmed()');
    if (_confirmationCompleter != null && !_confirmationCompleter!.isCompleted) {
      final toolName = state is AgentAwaitingConfirmation
          ? (state as AgentAwaitingConfirmation).pending.toolName
          : 'action';
      debugPrint('[AgentBloc] Completing confirmation completer with true (APPROVED). Emitting AgentToolCalling("$toolName")');
      _confirmationCompleter!.complete(true);
      _confirmationCompleter = null;
      emit(AgentToolCalling(toolName));
    } else {
      debugPrint('[AgentBloc] WARNING: AgentActionConfirmed received but no pending completer found.');
    }
  }

  void _onActionDenied(
    AgentActionDenied event,
    Emitter<AgentState> emit,
  ) {
    debugPrint('[AgentBloc] Received event: AgentActionDenied()');
    if (_confirmationCompleter != null && !_confirmationCompleter!.isCompleted) {
      debugPrint('[AgentBloc] Completing confirmation completer with false (DECLINED). Emitting AgentLoading()');
      _confirmationCompleter!.complete(false);
      _confirmationCompleter = null;
      emit(AgentLoading());
    } else {
      debugPrint('[AgentBloc] WARNING: AgentActionDenied received but no pending completer found.');
    }
  }

  @override
  Future<void> close() {
    if (_confirmationCompleter != null && !_confirmationCompleter!.isCompleted) {
      debugPrint('[AgentBloc] BLoC closing. Completing pending completer with false.');
      _confirmationCompleter!.complete(false);
    }
    return super.close();
  }
}
