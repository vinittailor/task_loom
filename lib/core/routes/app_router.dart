import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/agent/presentation/bloc/agent_bloc.dart';
import '../../features/agent/presentation/pages/agent_page.dart';
import '../../features/notes/presentation/bloc/notes_bloc.dart';
import '../../features/notes/presentation/pages/notes_page.dart';
import '../di/injection_container.dart';

/// App routing configuration using GoRouter.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => BlocProvider<AgentBloc>(
        create: (context) => getIt<AgentBloc>(),
        child: const AgentPage(),
      ),
    ),
    GoRoute(
      path: '/notes',
      builder: (context, state) => BlocProvider<NotesBloc>(
        create: (context) => getIt<NotesBloc>(),
        child: const NotesPage(),
      ),
    ),
  ],
);
