import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Shows a consistent dark-themed confirmation dialog and returns `true` if
/// the user confirmed, or `false` if cancelled/dismissed.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required IconData icon,
  required Color iconColor,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final scheme = theme.colorScheme;

      return AlertDialog(
        icon: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(color: iconColor.withValues(alpha: 0.3)),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: scheme.onSurface,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(cancelLabel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: isDestructive
                        ? AppTheme.destructiveColor.withValues(alpha: 0.9)
                        : scheme.primary,
                    foregroundColor:
                        isDestructive ? Colors.white : scheme.onPrimary,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(confirmLabel),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
  return result ?? false;
}

Future<bool> showConfirmLogoutDialog(BuildContext context) {
  return showAppConfirmDialog(
    context,
    icon: Icons.logout_rounded,
    iconColor: Theme.of(context).colorScheme.error,
    title: 'Sign Out?',
    message: 'You will need to sign in again to access your personal tasks.',
    confirmLabel: 'Sign Out',
    isDestructive: true,
  );
}

Future<bool> showConfirmExitDialog(BuildContext context) {
  return showAppConfirmDialog(
    context,
    icon: Icons.exit_to_app_rounded,
    iconColor: Theme.of(context).colorScheme.primary,
    title: 'Exit App',
    message: 'Are you sure you want to exit the app?',
    confirmLabel: 'Exit',
    cancelLabel: 'Cancel',
  );
}
