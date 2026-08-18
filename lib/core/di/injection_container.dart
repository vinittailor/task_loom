import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import '../../features/agent/data/datasources/agent_remote_data_source.dart';
import '../../features/agent/data/repositories/agent_repository_impl.dart';
import '../../features/agent/domain/repositories/agent_repository.dart';
import '../../features/agent/domain/usecases/ask_agent.dart';
import '../../features/agent/presentation/bloc/agent_bloc.dart';
import '../../features/notes/data/datasources/notes_local_data_source.dart';
import '../../features/notes/data/datasources/notes_remote_data_source.dart';
import '../../features/notes/data/repositories/notes_repository_impl.dart';
import '../../features/notes/domain/repositories/notes_repository.dart';
import '../../features/notes/domain/usecases/get_relevant_chunks.dart';
import '../../features/notes/domain/usecases/save_note.dart';
import '../../features/notes/presentation/bloc/notes_bloc.dart';
import '../database/object_box.dart';
import '../network/dio_client.dart';

final getIt = GetIt.instance;

/// Central Dependency Injection initialization.
Future<void> initInjection() async {
  // ---------------------------------------------------------------------------
  // Core Services
  // ---------------------------------------------------------------------------

  // Single Dio instance registered globally for network calls
  getIt.registerLazySingleton<Dio>(() => DioClient.createDio());

  // ObjectBox local database store initialized once and registered in getIt
  final objectBox = await ObjectBox.create();
  getIt.registerSingleton<ObjectBox>(objectBox);

  // ---------------------------------------------------------------------------
  // Feature Registrations
  // ---------------------------------------------------------------------------
  _initNotesDependencies();
  _initAgentDependencies();
}

/// Feature DI registration for Notes feature
void _initNotesDependencies() {
  // Data Sources
  getIt.registerLazySingleton<NotesRemoteDataSource>(
    () => NotesRemoteDataSourceImpl(dio: getIt<Dio>()),
  );

  getIt.registerLazySingleton<NotesLocalDataSource>(
    () => NotesLocalDataSourceImpl(objectBox: getIt<ObjectBox>()),
  );

  // Repositories
  getIt.registerLazySingleton<NotesRepository>(
    () => NotesRepositoryImpl(
      remoteDataSource: getIt<NotesRemoteDataSource>(),
      localDataSource: getIt<NotesLocalDataSource>(),
    ),
  );

  // Use Cases
  getIt.registerLazySingleton<SaveNote>(
    () => SaveNote(getIt<NotesRepository>()),
  );

  getIt.registerLazySingleton<GetRelevantChunks>(
    () => GetRelevantChunks(getIt<NotesRepository>()),
  );

  // BLoC
  getIt.registerFactory<NotesBloc>(
    () => NotesBloc(saveNote: getIt<SaveNote>()),
  );
}

/// Feature DI registration for Agent feature
void _initAgentDependencies() {
  // Data Sources
  getIt.registerLazySingleton<AgentRemoteDataSource>(
    () => AgentRemoteDataSourceImpl(dio: getIt<Dio>()),
  );

  // Repositories
  getIt.registerLazySingleton<AgentRepository>(
    () => AgentRepositoryImpl(
      remoteDataSource: getIt<AgentRemoteDataSource>(),
      getRelevantChunks: getIt<GetRelevantChunks>(),
    ),
  );

  // Use Cases
  getIt.registerLazySingleton<AskAgent>(
    () => AskAgent(getIt<AgentRepository>()),
  );

  // BLoCs
  getIt.registerFactory<AgentBloc>(
    () => AgentBloc(askAgent: getIt<AskAgent>()),
  );
}
