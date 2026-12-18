import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:getfly_todo/core/network/network_providers.dart';
import 'package:getfly_todo/core/storage/secure_storage_service.dart';
import 'package:getfly_todo/core/utils/validators.dart';
import 'package:getfly_todo/features/auth/models/user_model.dart';
import 'package:getfly_todo/features/auth/providers/auth_provider.dart';
import 'package:getfly_todo/features/auth/screens/login_screen.dart';
import 'package:getfly_todo/features/tasks/models/task_model.dart';
import 'package:getfly_todo/features/tasks/providers/task_provider.dart';
import 'package:getfly_todo/features/tasks/screens/create_task_screen.dart';
import 'package:getfly_todo/features/tasks/screens/dashboard_screen.dart';
import 'package:getfly_todo/features/tasks/screens/home_shell_screen.dart';
import 'package:getfly_todo/main.dart';

class InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> deleteToken() async => _token = null;
}

class FakeAuthNotifier extends AuthNotifier {
  FakeAuthNotifier(super.repo, AuthState initialState) {
    state = initialState;
  }

  @override
  Future<void> checkSession() async {}
}

class FakeTaskSummaryNotifier extends TaskSummaryNotifier {
  FakeTaskSummaryNotifier(super.repo, AsyncValue<TaskSummaryModel> initial) {
    state = initial;
  }

  @override
  Future<void> loadSummary() async {}
}

class FakeTaskListNotifier extends TaskListNotifier {
  FakeTaskListNotifier(super.repo, super.ref, TaskListState initial) {
    state = initial;
  }

  @override
  Future<void> fetchTasks({bool refresh = true}) async {}
}

void main() {
  group('FormValidators', () {
    test('rejects empty or invalid email and accepts valid email', () {
      expect(FormValidators.validateEmail(''), isNotNull);
      expect(FormValidators.validateEmail('not-an-email'), isNotNull);
      expect(FormValidators.validateEmail('intern@getfly.in'), isNull);
    });

    test('rejects empty task title and overly long title', () {
      expect(FormValidators.validateTaskTitle('   '), isNotNull);
      expect(FormValidators.validateTaskTitle('a' * 121), isNotNull);
      expect(FormValidators.validateTaskTitle('Ship release'), isNull);
    });

    test('enforces minimum password length', () {
      expect(FormValidators.validatePassword('short'), isNotNull);
      expect(FormValidators.validatePassword('StrongPass123!'), isNull);
    });
  });

  group('TaskModel overdue and upcoming rules', () {
    test('completed task with past dueDate is not overdue', () {
      final completedOverdue = TaskModel(
        id: '1',
        userId: 'u1',
        title: 'Old completed task',
        description: '',
        priority: TaskPriority.high,
        dueDate: DateTime.now().subtract(const Duration(days: 2)),
        isCompleted: true,
        completedAt: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(completedOverdue.isOverdue, isFalse);
      expect(completedOverdue.isUpcoming, isFalse);
    });

    test('incomplete task with past dueDate is overdue', () {
      final overdue = TaskModel(
        id: '2',
        userId: 'u1',
        title: 'Missed deadline',
        description: '',
        priority: TaskPriority.high,
        dueDate: DateTime.now().subtract(const Duration(hours: 3)),
        isCompleted: false,
      );

      expect(overdue.isOverdue, isTrue);
      expect(overdue.isUpcoming, isFalse);
    });

    test('incomplete task due in 3 days is upcoming', () {
      final upcoming = TaskModel(
        id: '3',
        userId: 'u1',
        title: 'Upcoming demo',
        description: '',
        priority: TaskPriority.medium,
        dueDate: DateTime.now().add(const Duration(days: 3)),
        isCompleted: false,
      );

      expect(upcoming.isOverdue, isFalse);
      expect(upcoming.isUpcoming, isTrue);
    });
  });

  group('Widget tests', () {
    testWidgets('shows LoginScreen when unauthenticated and validates empty form',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                ref.watch(authRepositoryProvider),
                const AuthState(status: AuthStatus.unauthenticated),
              ),
            ),
          ],
          child: const GetFlyTodoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pump();

      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('DashboardScreen displays summary counts', (tester) async {
      const summary = TaskSummaryModel(
        counts: TaskSummaryCounts(
          total: 6,
          pending: 4,
          completed: 2,
          overdue: 1,
          upcoming: 2,
        ),
        overdueTasks: [],
        upcomingTasks: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                ref.watch(authRepositoryProvider),
                const AuthState(
                  status: AuthStatus.authenticated,
                  user: UserModel(
                    id: 'u1',
                    name: 'Priya Sharma',
                    email: 'priya@example.com',
                  ),
                ),
              ),
            ),
            taskSummaryProvider.overrideWith(
              (ref) => FakeTaskSummaryNotifier(
                ref.watch(taskRepositoryProvider),
                const AsyncValue.data(summary),
              ),
            ),
          ],
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hello, Priya'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Upcoming (7d)'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets(
        'HomeShellScreen shows exit dialog on back press and cancels cleanly, while pushed screens pop normally',
        (tester) async {
      const summary = TaskSummaryModel(
        counts: TaskSummaryCounts(),
        overdueTasks: [],
        upcomingTasks: [],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
            authProvider.overrideWith(
              (ref) => FakeAuthNotifier(
                ref.watch(authRepositoryProvider),
                const AuthState(
                  status: AuthStatus.authenticated,
                  user: UserModel(
                    id: 'u1',
                    name: 'Priya Sharma',
                    email: 'priya@example.com',
                  ),
                ),
              ),
            ),
            taskSummaryProvider.overrideWith(
              (ref) => FakeTaskSummaryNotifier(
                ref.watch(taskRepositoryProvider),
                const AsyncValue.data(summary),
              ),
            ),
            taskListProvider.overrideWith(
              (ref) => FakeTaskListNotifier(
                ref.watch(taskRepositoryProvider),
                ref,
                const TaskListState(),
              ),
            ),
          ],
          child: const GetFlyTodoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeShellScreen), findsOneWidget);

      // Push CreateTaskScreen and press system back -> should pop normally without exit dialog
      await tester.tap(find.text('New Task'));
      await tester.pumpAndSettle();
      expect(find.byType(CreateTaskScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CreateTaskScreen), findsNothing);
      expect(find.text('Are you sure you want to exit the app?'), findsNothing);

      // Press system back on HomeShellScreen -> should show exit confirmation dialog
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Are you sure you want to exit the app?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);

      // Tapping Cancel dismisses dialog and keeps app open
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Are you sure you want to exit the app?'), findsNothing);
      expect(find.byType(HomeShellScreen), findsOneWidget);
    });
  });
}
