import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/priority_badge.dart';
import '../models/task_model.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onTap;
  final VoidCallback? onToggleComplete;
  final bool isBusy;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    this.onToggleComplete,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isOverdue = task.isOverdue;
    final isCompleted = task.isCompleted;

    final borderColor = isOverdue
        ? AppTheme.overdueColor.withValues(alpha: 0.45)
        : isCompleted
            ? AppTheme.completedColor.withValues(alpha: 0.25)
            : scheme.outlineVariant.withValues(alpha: 0.85);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isCompleted
          ? scheme.surfaceContainerLow.withValues(alpha: 0.72)
          : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: isBusy
                    ? const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                      )
                    : InkWell(
                        onTap: onToggleComplete,
                        borderRadius: BorderRadius.circular(18),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: Icon(
                              isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              key: ValueKey(isCompleted),
                              color: isCompleted
                                  ? AppTheme.completedColor
                                  : isOverdue
                                      ? AppTheme.overdueColor
                                      : scheme.outline,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: scheme.onSurfaceVariant,
                              color: isCompleted
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                        ),
                      ],
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.35,
                          color: isCompleted
                              ? scheme.onSurfaceVariant.withValues(alpha: 0.75)
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PriorityBadge(priority: task.priority, compact: true),
                        _StatusPill(task: task),
                        _DueDateChip(
                          label: DateFormatter.formatDueSummary(
                            task.dueDate,
                            isCompleted: isCompleted,
                          ),
                          isOverdue: isOverdue,
                          isCompleted: isCompleted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DueDateChip extends StatelessWidget {
  final String label;
  final bool isOverdue;
  final bool isCompleted;

  const _DueDateChip({
    required this.label,
    required this.isOverdue,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = isOverdue
        ? AppTheme.overdueColor
        : isCompleted
            ? scheme.onSurfaceVariant.withValues(alpha: 0.75)
            : scheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isOverdue ? Icons.event_busy_rounded : Icons.schedule_rounded,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: isOverdue ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final TaskModel task;

  const _StatusPill({required this.task});

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color color;

    if (task.isCompleted) {
      label = 'Completed';
      color = AppTheme.completedColor;
    } else if (task.isOverdue) {
      label = 'Overdue';
      color = AppTheme.overdueColor;
    } else if (task.isUpcoming) {
      label = 'Upcoming';
      color = AppTheme.upcomingColor;
    } else {
      label = 'Pending';
      color = Theme.of(context).colorScheme.primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
