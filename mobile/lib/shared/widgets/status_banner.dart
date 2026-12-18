import 'package:flutter/material.dart';

class StatusBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final IconData? icon;

  const StatusBanner({
    super.key,
    required this.message,
    this.isError = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bg = isError
        ? scheme.errorContainer.withValues(alpha: 0.7)
        : scheme.primaryContainer.withValues(alpha: 0.6);
    final border = isError
        ? scheme.error.withValues(alpha: 0.45)
        : scheme.primary.withValues(alpha: 0.4);
    final fg = isError ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    final iconColor = isError ? scheme.error : scheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon ??
                  (isError
                      ? Icons.error_outline_rounded
                      : Icons.info_outline_rounded),
              color: iconColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
