import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _dateTimeFormat = DateFormat('MMM d, y • h:mm a');
  static final DateFormat _dateOnlyFormat = DateFormat('EEE, MMM d, y');
  static final DateFormat _timeOnlyFormat = DateFormat('h:mm a');

  static String formatDateTime(DateTime dateTime) {
    return _dateTimeFormat.format(dateTime.toLocal());
  }

  static String formatDateOnly(DateTime dateTime) {
    return _dateOnlyFormat.format(dateTime.toLocal());
  }

  static String formatTimeOnly(DateTime dateTime) {
    return _timeOnlyFormat.format(dateTime.toLocal());
  }

  static String formatDueSummary(DateTime dueDate, {bool isCompleted = false}) {
    final localDue = dueDate.toLocal();
    final now = DateTime.now();

    if (!isCompleted && localDue.isBefore(now)) {
      final diff = now.difference(localDue);
      if (diff.inDays >= 1) {
        return 'Overdue by ${diff.inDays}d • ${formatDateTime(localDue)}';
      }
      if (diff.inHours >= 1) {
        return 'Overdue by ${diff.inHours}h • ${formatTimeOnly(localDue)}';
      }
      return 'Overdue • ${formatTimeOnly(localDue)}';
    }

    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(localDue.year, localDue.month, localDue.day);
    final dayDiff = dueDay.difference(today).inDays;

    if (dayDiff == 0) {
      return 'Today • ${formatTimeOnly(localDue)}';
    }
    if (dayDiff == 1) {
      return 'Tomorrow • ${formatTimeOnly(localDue)}';
    }
    return formatDateTime(localDue);
  }
}
