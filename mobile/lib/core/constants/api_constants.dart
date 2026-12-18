class ApiConstants {
  ApiConstants._();

  /// Base URL configured at build time via:
  /// `--dart-define=API_BASE_URL=http://10.0.2.2:5000/api`
  /// Defaults to Android emulator loopback to host localhost:5000.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Auth endpoints
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String logout = '/auth/logout';

  // Task endpoints
  static const String tasks = '/tasks';
  static const String taskSummary = '/tasks/summary';
  static String taskById(String id) => '/tasks/$id';
  static String completeTask(String id) => '/tasks/$id/complete';
  static String reopenTask(String id) => '/tasks/$id/reopen';

  // Profile endpoints
  static const String profile = '/profile';
  static const String changePassword = '/profile/password';
}
