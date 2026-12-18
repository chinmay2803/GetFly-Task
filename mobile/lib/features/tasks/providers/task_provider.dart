import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/task_repository.dart';
import '../models/task_model.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return TaskRepository(dio: dioClient.dio);
});

class TaskFilterState {
  final String search;
  final TaskStatusFilter status;
  final TaskPriority? priority;
  final TaskSortBy sortBy;
  final bool sortAscending;

  const TaskFilterState({
    this.search = '',
    this.status = TaskStatusFilter.all,
    this.priority,
    this.sortBy = TaskSortBy.dueDate,
    this.sortAscending = true,
  });

  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      status != TaskStatusFilter.all ||
      priority != null;

  TaskFilterState copyWith({
    String? search,
    TaskStatusFilter? status,
    TaskPriority? priority,
    bool clearPriority = false,
    TaskSortBy? sortBy,
    bool? sortAscending,
  }) {
    return TaskFilterState(
      search: search ?? this.search,
      status: status ?? this.status,
      priority: clearPriority ? null : (priority ?? this.priority),
      sortBy: sortBy ?? this.sortBy,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }
}

class TaskListState {
  final List<TaskModel> tasks;
  final TaskPagination? pagination;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  const TaskListState({
    this.tasks = const [],
    this.pagination,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  TaskListState copyWith({
    List<TaskModel>? tasks,
    TaskPagination? pagination,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TaskListState(
      tasks: tasks ?? this.tasks,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TaskSummaryNotifier extends StateNotifier<AsyncValue<TaskSummaryModel>> {
  final TaskRepository _repository;

  TaskSummaryNotifier(this._repository) : super(const AsyncValue.loading());

  Future<void> loadSummary() async {
    if (!state.hasValue) {
      state = const AsyncValue.loading();
    }
    try {
      final summary = await _repository.getSummary();
      state = AsyncValue.data(summary);
    } on ApiException catch (e, st) {
      state = AsyncValue.error(e.message, st);
    } catch (e, st) {
      state = AsyncValue.error('Failed to load dashboard summary.', st);
    }
  }
}

final taskSummaryProvider =
    StateNotifierProvider<TaskSummaryNotifier, AsyncValue<TaskSummaryModel>>(
  (ref) {
    final authStatus = ref.watch(authProvider.select((s) => s.status));
    final repo = ref.watch(taskRepositoryProvider);
    final notifier = TaskSummaryNotifier(repo);
    if (authStatus == AuthStatus.authenticated) {
      notifier.loadSummary();
    }
    return notifier;
  },
);

final taskFilterProvider = StateProvider<TaskFilterState>((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return const TaskFilterState();
});

class TaskListNotifier extends StateNotifier<TaskListState> {
  final TaskRepository _repository;
  final Ref _ref;

  TaskListNotifier(this._repository, this._ref) : super(const TaskListState());

  Future<void> fetchTasks({bool refresh = true}) async {
    final filter = _ref.read(taskFilterProvider);
    if (refresh) {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    try {
      final result = await _repository.getTasks(
        search: filter.search,
        status: filter.status,
        priority: filter.priority,
        sortBy: filter.sortBy,
        sortAscending: filter.sortAscending,
        page: 1,
        limit: 20,
      );
      state = state.copyWith(
        tasks: result.tasks,
        pagination: result.pagination,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load tasks. Please try again.',
      );
    }
  }

  Future<void> loadMore() async {
    final pagination = state.pagination;
    if (state.isLoadingMore || pagination == null || !pagination.hasNextPage) {
      return;
    }

    final filter = _ref.read(taskFilterProvider);
    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _repository.getTasks(
        search: filter.search,
        status: filter.status,
        priority: filter.priority,
        sortBy: filter.sortBy,
        sortAscending: filter.sortAscending,
        page: pagination.page + 1,
        limit: pagination.limit,
      );
      state = state.copyWith(
        tasks: [...state.tasks, ...result.tasks],
        pagination: result.pagination,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<TaskModel> createTask({
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
  }) async {
    final created = await _repository.createTask(
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
    );
    await Future.wait([
      fetchTasks(refresh: false),
      _ref.read(taskSummaryProvider.notifier).loadSummary(),
    ]);
    return created;
  }

  Future<TaskModel> updateTask({
    required String id,
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
  }) async {
    final updated = await _repository.updateTask(
      id: id,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
    );
    await Future.wait([
      fetchTasks(refresh: false),
      _ref.read(taskSummaryProvider.notifier).loadSummary(),
    ]);
    return updated;
  }

  Future<TaskModel> toggleCompletion(TaskModel task) async {
    final updated = task.isCompleted
        ? await _repository.reopenTask(task.id)
        : await _repository.completeTask(task.id);
    await Future.wait([
      fetchTasks(refresh: false),
      _ref.read(taskSummaryProvider.notifier).loadSummary(),
    ]);
    return updated;
  }

  Future<void> deleteTask(String id) async {
    await _repository.deleteTask(id);
    await Future.wait([
      fetchTasks(refresh: false),
      _ref.read(taskSummaryProvider.notifier).loadSummary(),
    ]);
  }
}

final taskListProvider =
    StateNotifierProvider<TaskListNotifier, TaskListState>((ref) {
  final authStatus = ref.watch(authProvider.select((s) => s.status));
  ref.watch(taskFilterProvider);
  final repo = ref.watch(taskRepositoryProvider);
  final notifier = TaskListNotifier(repo, ref);
  if (authStatus == AuthStatus.authenticated) {
    notifier.fetchTasks();
  }
  return notifier;
});

final selectedNavTabProvider = StateProvider<int>((ref) {
  ref.watch(authProvider.select((s) => s.user?.id));
  return 0;
});
