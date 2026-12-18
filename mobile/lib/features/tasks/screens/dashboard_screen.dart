import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../widgets/summary_card.dart';
import '../widgets/task_card.dart';
import 'create_task_screen.dart';
import 'task_detail_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final Set<String> _busyIds = {};

  void _navigateToFilteredTasks(TaskStatusFilter status) {
    ref.read(taskFilterProvider.notifier).state = TaskFilterState(status: status);
    ref.read(selectedNavTabProvider.notifier).state = 1;
  }

  Future<void> _toggleTask(TaskModel task) async {
    setState(() => _busyIds.add(task.id));
    try {
      final updated =
          await ref.read(taskListProvider.notifier).toggleCompletion(task);
      if (mounted) {
        if (updated.isCompleted) {
          AppFeedback.showSuccess(context, 'Task marked as completed');
        } else {
          AppFeedback.showInfo(context, 'Task reopened');
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        AppFeedback.showError(context, e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _busyIds.remove(task.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final summaryAsync = ref.watch(taskSummaryProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              ref.read(taskSummaryProvider.notifier).loadSummary();
              ref.read(taskListProvider.notifier).fetchTasks();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: summaryAsync.when(
        loading: () => const LoadingView(message: 'Loading your overview...'),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.read(taskSummaryProvider.notifier).loadSummary(),
        ),
        data: (summary) {
          final counts = summary.counts;
          final firstName = (user?.name ?? 'there').split(' ').first;

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(taskSummaryProvider.notifier).loadSummary(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                final crossAxisCount = isWide ? 4 : 2;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      children: [
                        _GreetingHeader(
                          firstName: firstName,
                          pendingCount: counts.pending,
                          completedCount: counts.completed,
                          totalCount: counts.total,
                        ),
                        const SizedBox(height: 18),
                        GridView(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 138,
                          ),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            SummaryCard(
                              label: 'Pending',
                              count: counts.pending,
                              icon: Icons.pending_actions_rounded,
                              accentColor: scheme.primary,
                              onTap: () => _navigateToFilteredTasks(
                                TaskStatusFilter.pending,
                              ),
                            ),
                            SummaryCard(
                              label: 'Completed',
                              count: counts.completed,
                              icon: Icons.task_alt_rounded,
                              accentColor: AppTheme.completedColor,
                              onTap: () => _navigateToFilteredTasks(
                                TaskStatusFilter.completed,
                              ),
                            ),
                            SummaryCard(
                              label: 'Overdue',
                              count: counts.overdue,
                              icon: Icons.warning_amber_rounded,
                              accentColor: AppTheme.overdueColor,
                              onTap: () => _navigateToFilteredTasks(
                                TaskStatusFilter.overdue,
                              ),
                            ),
                            SummaryCard(
                              label: 'Upcoming (7d)',
                              count: counts.upcoming,
                              icon: Icons.upcoming_rounded,
                              accentColor: AppTheme.upcomingColor,
                              onTap: () => _navigateToFilteredTasks(
                                TaskStatusFilter.upcoming,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (counts.total == 0)
                          EmptyStateView(
                            icon: Icons.checklist_rounded,
                            title: 'No tasks yet',
                            subtitle:
                                'Create your first personal task with a priority and due date to start organizing your day.',
                            actionLabel: 'Create Task',
                            onAction: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const CreateTaskScreen(),
                                ),
                              );
                            },
                          )
                        else ...[
                          if (summary.overdueTasks.isNotEmpty) ...[
                            _SectionHeader(
                              title: 'Needs Attention',
                              count: counts.overdue,
                              color: AppTheme.overdueColor,
                              onSeeAll: () => _navigateToFilteredTasks(
                                TaskStatusFilter.overdue,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...summary.overdueTasks.map(
                              (task) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TaskCard(
                                  task: task,
                                  isBusy: _busyIds.contains(task.id),
                                  onToggleComplete: () => _toggleTask(task),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            TaskDetailScreen(taskId: task.id),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          _SectionHeader(
                            title: 'Upcoming (Next 7 Days)',
                            count: counts.upcoming,
                            color: AppTheme.upcomingColor,
                            onSeeAll: () => _navigateToFilteredTasks(
                              TaskStatusFilter.upcoming,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (summary.upcomingTasks.isEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 18,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppTheme.completedColor
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.event_available_rounded,
                                        color: AppTheme.completedColor,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'No incomplete tasks due in the next 7 days.',
                                        style:
                                            theme.textTheme.bodyMedium?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ...summary.upcomingTasks.map(
                              (task) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TaskCard(
                                  task: task,
                                  isBusy: _busyIds.contains(task.id),
                                  onToggleComplete: () => _toggleTask(task),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            TaskDetailScreen(taskId: task.id),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  final String firstName;
  final int pendingCount;
  final int completedCount;
  final int totalCount;

  const _GreetingHeader({
    required this.firstName,
    required this.pendingCount,
    required this.completedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $firstName',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                pendingCount == 0
                    ? 'You are all caught up on pending tasks.'
                    : 'You have $pendingCount pending ${pendingCount == 1 ? 'task' : 'tasks'} to track.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (totalCount > 0) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.8),
              ),
            ),
            child: Text(
              '$completedCount/$totalCount done',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppTheme.completedColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.color,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: const Text('See all'),
        ),
      ],
    );
  }
}
