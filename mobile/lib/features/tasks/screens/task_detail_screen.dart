import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/confirm_delete_dialog.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/priority_badge.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import 'edit_task_screen.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  final String taskId;

  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  TaskModel? _task;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTask();
  }

  Future<void> _loadTask() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final task =
          await ref.read(taskRepositoryProvider).getTaskById(widget.taskId);
      if (mounted) {
        setState(() {
          _task = task;
          _isLoading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load task details.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleCompletion() async {
    final current = _task;
    if (current == null) return;
    setState(() => _isMutating = true);
    try {
      final updated =
          await ref.read(taskListProvider.notifier).toggleCompletion(current);
      if (mounted) {
        setState(() {
          _task = updated;
          _isMutating = false;
        });
        if (updated.isCompleted) {
          AppFeedback.showSuccess(context, 'Task marked as completed');
        } else {
          AppFeedback.showInfo(context, 'Task reopened');
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isMutating = false);
        AppFeedback.showError(context, e.message);
      }
    }
  }

  Future<void> _deleteTask() async {
    final current = _task;
    if (current == null) return;
    final confirmed = await showConfirmDeleteDialog(
      context,
      taskTitle: current.title,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await ref.read(taskListProvider.notifier).deleteTask(current.id);
      if (mounted) {
        AppFeedback.showInfo(context, 'Task deleted');
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isMutating = false);
        AppFeedback.showError(context, e.message);
      }
    }
  }

  Future<void> _editTask() async {
    final current = _task;
    if (current == null) return;
    final updated = await Navigator.of(context).push<TaskModel>(
      MaterialPageRoute(builder: (_) => EditTaskScreen(task: current)),
    );
    if (updated != null && mounted) {
      setState(() => _task = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final task = _task;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          if (task != null) ...[
            IconButton(
              tooltip: 'Edit task',
              onPressed: _isMutating ? null : _editTask,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete task',
              onPressed: _isMutating ? null : _deleteTask,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: scheme.error,
              ),
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const LoadingView(message: 'Loading task details...')
          : _errorMessage != null || task == null
              ? ErrorView(
                  message: _errorMessage ?? 'Task not found.',
                  onRetry: _loadTask,
                )
              : SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          _StatusBanner(task: task),
                          const SizedBox(height: 16),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          task.title,
                                          style: theme.textTheme.headlineSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            height: 1.25,
                                            decoration: task.isCompleted
                                                ? TextDecoration.lineThrough
                                                : null,
                                            decorationColor:
                                                scheme.onSurfaceVariant,
                                            color: task.isCompleted
                                                ? scheme.onSurfaceVariant
                                                : scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      PriorityBadge(priority: task.priority),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    'DESCRIPTION',
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    task.description.isNotEmpty
                                        ? task.description
                                        : 'No description provided.',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      height: 1.45,
                                      color: task.description.isNotEmpty
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant,
                                      fontStyle: task.description.isEmpty
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                  const Divider(height: 32),
                                  _MetadataRow(
                                    icon: Icons.event_rounded,
                                    label: 'Due date',
                                    value: DateFormatter.formatDateTime(
                                      task.dueDate,
                                    ),
                                    valueColor: task.isOverdue
                                        ? AppTheme.overdueColor
                                        : null,
                                  ),
                                  if (task.completedAt != null) ...[
                                    const SizedBox(height: 12),
                                    _MetadataRow(
                                      icon: Icons.check_circle_outline_rounded,
                                      label: 'Completed at',
                                      value: DateFormatter.formatDateTime(
                                        task.completedAt!,
                                      ),
                                      valueColor: AppTheme.completedColor,
                                    ),
                                  ],
                                  if (task.createdAt != null) ...[
                                    const SizedBox(height: 12),
                                    _MetadataRow(
                                      icon: Icons.access_time_rounded,
                                      label: 'Created',
                                      value: DateFormatter.formatDateTime(
                                        task.createdAt!,
                                      ),
                                    ),
                                  ],
                                  if (task.updatedAt != null) ...[
                                    const SizedBox(height: 12),
                                    _MetadataRow(
                                      icon: Icons.update_rounded,
                                      label: 'Last updated',
                                      value: DateFormatter.formatDateTime(
                                        task.updatedAt!,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: task.isCompleted
                                  ? scheme.primary
                                  : AppTheme.completedColor,
                              foregroundColor: task.isCompleted
                                  ? scheme.onPrimary
                                  : const Color(0xFF06281E),
                            ),
                            onPressed: _isMutating ? null : _toggleCompletion,
                            icon: _isMutating
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    task.isCompleted
                                        ? Icons.replay_rounded
                                        : Icons.check_circle_outline_rounded,
                                  ),
                            label: Text(
                              task.isCompleted
                                  ? 'Reopen Task'
                                  : 'Mark as Completed',
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isMutating ? null : _editTask,
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  label: const Text('Edit'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: scheme.error,
                                    backgroundColor:
                                        scheme.error.withValues(alpha: 0.08),
                                    side: BorderSide(
                                      color: scheme.error.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: _isMutating ? null : _deleteTask,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Delete'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final TaskModel task;

  const _StatusBanner({required this.task});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    late final Color color;
    late final IconData icon;
    late final String title;
    late final String subtitle;

    if (task.isCompleted) {
      color = AppTheme.completedColor;
      icon = Icons.task_alt_rounded;
      title = 'Completed';
      subtitle = 'You can reopen this task anytime if more work is needed.';
    } else if (task.isOverdue) {
      color = AppTheme.overdueColor;
      icon = Icons.warning_amber_rounded;
      title = 'Overdue';
      subtitle =
          'This task is past its due date and still marked incomplete.';
    } else if (task.isUpcoming) {
      color = AppTheme.upcomingColor;
      icon = Icons.upcoming_rounded;
      title = 'Upcoming';
      subtitle = 'Due within the next 7 days.';
    } else {
      color = theme.colorScheme.primary;
      icon = Icons.pending_actions_rounded;
      title = 'Pending';
      subtitle = 'Scheduled for later.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
