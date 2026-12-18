import 'package:flutter/material.dart';
import 'app_dialogs.dart';

Future<bool> showConfirmDeleteDialog(
  BuildContext context, {
  required String taskTitle,
}) {
  return showAppConfirmDialog(
    context,
    icon: Icons.delete_outline_rounded,
    iconColor: Theme.of(context).colorScheme.error,
    title: 'Delete Task?',
    message:
        'Are you sure you want to permanently delete "$taskTitle"? This action cannot be undone.',
    confirmLabel: 'Delete',
    isDestructive: true,
  );
}
