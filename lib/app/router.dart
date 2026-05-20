import 'package:go_router/go_router.dart';

import '../features/habits/presentation/habits_screen.dart';
import '../features/reminders/presentation/reminders_screen.dart';
import '../features/spending/presentation/spending_screen.dart';
import '../features/tasks/presentation/tasks_screen.dart';
import '../features/today/presentation/today_screen.dart';
import 'shell_scaffold.dart';

final GoRouter router = GoRouter(
  initialLocation: '/today',
  routes: <RouteBase>[
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return LifeHubShellScaffold(navigationShell: navigationShell);
      },
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/today',
              name: 'today',
              builder: (context, state) => const TodayScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/tasks',
              name: 'tasks',
              builder: (context, state) => const TasksScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/habits',
              name: 'habits',
              builder: (context, state) => const HabitsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/spending',
              name: 'spending',
              builder: (context, state) => const SpendingScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/reminders',
              name: 'reminders',
              builder: (context, state) => const RemindersScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
