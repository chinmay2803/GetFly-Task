import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/priority_badge.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../widgets/task_card.dart';
import 'create_task_screen.dart';
import 'task_detail_screen.dart';

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(taskFilterProvider).search;
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(taskListProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final current = ref.read(taskFilterProvider);
      if (current.search != value) {
        ref.read(taskFilterProvider.notifier).state =
            current.copyWith(search: value);
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    final current = ref.read(taskFilterProvider);
    if (current.search.isNotEmpty) {
      ref.read(taskFilterProvider.notifier).state =
          current.copyWith(search: '');
    }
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
    final filter = ref.watch(taskFilterProvider);
    final taskState = ref.watch(taskListProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_searchController.text != filter.search && filter.search.isEmpty) {
      _searchController.clear();
    }

    final totalCount = taskState.pagination?.total ?? taskState.tasks.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          PopupMenuButton<TaskSortBy>(
            tooltip: 'Sort by',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (sortBy) {
              ref.read(taskFilterProvider.notifier).state =
                  filter.copyWith(sortBy: sortBy);
            },
            itemBuilder: (context) => TaskSortBy.values
                .map(
                  (sort) => PopupMenuItem(
                    value: sort,
                    child: Row(
                      children: [
                        Icon(
                          filter.sortBy == sort
                              ? Icons.check_rounded
                              : Icons.circle_outlined,
                          size: 18,
                          color: filter.sortBy == sort
                              ? scheme.primary
                              : Colors.transparent,
                        ),
                        const SizedBox(width: 8),
                        Text('Sort by ${sort.label}'),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          IconButton(
            tooltip: filter.sortAscending ? 'Ascending' : 'Descending',
            onPressed: () {
              ref.read(taskFilterProvider.notifier).state =
                  filter.copyWith(sortAscending: !filter.sortAscending);
            },
            icon: Icon(
              filter.sortAscending
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    hintText: 'Search by title or description...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: _clearSearch,
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: TaskStatusFilter.values.map(
                    (status) {
                      final isSelected = filter.status == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          showCheckmark: false,
                          label: Text(status.label),
                          selected: isSelected,
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? scheme.primary.withValues(alpha: 0.45)
                                : scheme.outlineVariant.withValues(alpha: 0.8),
                          ),
                          onSelected: (_) {
                            ref.read(taskFilterProvider.notifier).state =
                                filter.copyWith(status: status);
                          },
                        ),
                      );
                    },
                  ).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _PriorityMenuChip(
                      selectedPriority: filter.priority,
                      onSelected: (priority) {
                        ref.read(taskFilterProvider.notifier).state =
                            priority == null
                                ? filter.copyWith(clearPriority: true)
                                : filter.copyWith(priority: priority);
                      },
                    ),
                    if (filter.hasActiveFilters) ...[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          foregroundColor: scheme.onSurfaceVariant,
                        ),
                        onPressed: () {
                          _clearSearch();
                          ref.read(taskFilterProvider.notifier).state =
                              const TaskFilterState();
                        },
                        icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                        label: const Text(
                          'Reset',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (!taskState.isLoading || taskState.tasks.isNotEmpty)
                      Text(
                        '$totalCount ${totalCount == 1 ? 'task' : 'tasks'}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _buildBody(taskState, filter),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TaskListState taskState, TaskFilterState filter) {
    if (taskState.isLoading && taskState.tasks.isEmpty) {
      return const LoadingView(message: 'Loading tasks...');
    }

    if (taskState.errorMessage != null && taskState.tasks.isEmpty) {
      return ErrorView(
        message: taskState.errorMessage!,
        onRetry: () => ref.read(taskListProvider.notifier).fetchTasks(),
      );
    }

    if (taskState.tasks.isEmpty) {
      if (filter.hasActiveFilters) {
        return EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'No matching tasks',
          subtitle:
              'Try adjusting your search query or clearing active filters.',
          actionLabel: 'Clear Filters',
          onAction: () {
            _clearSearch();
            ref.read(taskFilterProvider.notifier).state =
                const TaskFilterState();
          },
        );
      }
      return EmptyStateView(
        icon: Icons.inbox_outlined,
        title: 'No tasks yet',
        subtitle:
            'Stay organized by creating your first personal task with a priority and due date.',
        actionLabel: 'Create Task',
        onAction: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateTaskScreen()),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(taskListProvider.notifier).fetchTasks(),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: taskState.tasks.length + (taskState.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= taskState.tasks.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final task = taskState.tasks[index];
          return TaskCard(
            task: task,
            isBusy: _busyIds.contains(task.id),
            onToggleComplete: () => _toggleTask(task),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TaskDetailScreen(taskId: task.id),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PriorityMenuChip extends StatelessWidget {
  final TaskPriority? selectedPriority;
  final ValueChanged<TaskPriority?> onSelected;

  const _PriorityMenuChip({
    required this.selectedPriority,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasSelection = selectedPriority != null;
    final dotColor = hasSelection
        ? PriorityBadge.colorForPriority(selectedPriority!)
        : scheme.onSurfaceVariant;

    return PopupMenuButton<String>(
      tooltip: 'Filter by priority',
      onSelected: (value) {
        if (value == 'all') {
          onSelected(null);
        } else {
          onSelected(TaskPriority.fromString(value));
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'all',
          child: Row(
            children: [
              Icon(
                selectedPriority == null
                    ? Icons.check_rounded
                    : Icons.circle_outlined,
                size: 16,
                color: selectedPriority == null
                    ? scheme.primary
                    : Colors.transparent,
              ),
              const SizedBox(width: 8),
              const Text('All Priorities'),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        ...TaskPriority.values.map(
          (p) {
            final color = PriorityBadge.colorForPriority(p);
            final isSelected = selectedPriority == p;
            return PopupMenuItem(
              value: p.label,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${p.label} Priority')),
                  if (isSelected)
                    Icon(Icons.check_rounded, size: 16, color: scheme.primary),
                ],
              ),
            );
          },
        ),
      ],
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: hasSelection
              ? dotColor.withValues(alpha: 0.14)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasSelection
                ? dotColor.withValues(alpha: 0.45)
                : scheme.outlineVariant.withValues(alpha: 0.8),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasSelection)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              )
            else
              Icon(
                Icons.flag_outlined,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
            const SizedBox(width: 6),
            Text(
              hasSelection
                  ? '${selectedPriority!.label} Priority'
                  : 'Priority: All',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: hasSelection ? dotColor : scheme.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: hasSelection ? dotColor : scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
