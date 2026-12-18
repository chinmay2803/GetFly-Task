import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/tasks/screens/home_shell_screen.dart';
import 'shared/widgets/error_view.dart';
import 'shared/widgets/loading_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: GetFlyTodoApp()));
}

class GetFlyTodoApp extends StatelessWidget {
  const GetFlyTodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GetFly Personal To-Do',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: ThemeMode.dark,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).checkSession());
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    switch (authState.status) {
      case AuthStatus.initial:
        return const Scaffold(
          body: LoadingView(message: 'Restoring your workspace...'),
        );
      case AuthStatus.startupError:
        return Scaffold(
          body: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorView(
                  message: authState.errorMessage ??
                      'Unable to reach the server right now.',
                  onRetry: () =>
                      ref.read(authProvider.notifier).checkSession(),
                ),
                TextButton(
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  child: const Text('Sign out and switch account'),
                ),
              ],
            ),
          ),
        );
      case AuthStatus.authenticated:
        return const HomeShellScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}
