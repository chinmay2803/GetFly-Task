enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  final String label;
  const TaskPriority(this.label);

  static TaskPriority fromString(String value) {
    return TaskPriority.values.firstWhere(
      (p) => p.label.toLowerCase() == value.toLowerCase(),
      orElse: () => TaskPriority.medium,
    );
  }
}

enum TaskStatusFilter {
  all('all', 'All'),
  pending('pending', 'Pending'),
  overdue('overdue', 'Overdue'),
  upcoming('upcoming', 'Upcoming'),
  completed('completed', 'Completed');

  final String apiValue;
  final String label;
  const TaskStatusFilter(this.apiValue, this.label);
}

enum TaskSortBy {
  dueDate('dueDate', 'Due Date'),
  priority('priority', 'Priority'),
  createdAt('createdAt', 'Created'),
  title('title', 'Title');

  final String apiValue;
  final String label;
  const TaskSortBy(this.apiValue, this.label);
}

class TaskModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final TaskPriority priority;
  final DateTime dueDate;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.priority,
    required this.dueDate,
    required this.isCompleted,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  bool get isOverdue => !isCompleted && dueDate.isBefore(DateTime.now());

  bool get isUpcoming {
    if (isCompleted) return false;
    final now = DateTime.now();
    final sevenDays = now.add(const Duration(days: 7));
    return !dueDate.isBefore(now) && !dueDate.isAfter(sevenDays);
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      priority: TaskPriority.fromString((json['priority'] ?? 'Medium').toString()),
      dueDate: DateTime.parse(json['dueDate'].toString()).toLocal(),
      isCompleted: json['isCompleted'] == true,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())?.toLocal()
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal()
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())?.toLocal()
          : null,
    );
  }
}

class TaskPagination {
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPrevPage;

  const TaskPagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPrevPage,
  });

  factory TaskPagination.fromJson(Map<String, dynamic> json) {
    return TaskPagination(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      hasNextPage: json['hasNextPage'] == true,
      hasPrevPage: json['hasPrevPage'] == true,
    );
  }
}

class PaginatedTasksResult {
  final List<TaskModel> tasks;
  final TaskPagination pagination;

  const PaginatedTasksResult({
    required this.tasks,
    required this.pagination,
  });
}

class TaskSummaryCounts {
  final int total;
  final int pending;
  final int completed;
  final int overdue;
  final int upcoming;

  const TaskSummaryCounts({
    this.total = 0,
    this.pending = 0,
    this.completed = 0,
    this.overdue = 0,
    this.upcoming = 0,
  });

  factory TaskSummaryCounts.fromJson(Map<String, dynamic> json) {
    return TaskSummaryCounts(
      total: (json['total'] as num?)?.toInt() ?? 0,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      overdue: (json['overdue'] as num?)?.toInt() ?? 0,
      upcoming: (json['upcoming'] as num?)?.toInt() ?? 0,
    );
  }
}

class TaskSummaryModel {
  final TaskSummaryCounts counts;
  final List<TaskModel> overdueTasks;
  final List<TaskModel> upcomingTasks;

  const TaskSummaryModel({
    required this.counts,
    required this.overdueTasks,
    required this.upcomingTasks,
  });

  factory TaskSummaryModel.fromJson(Map<String, dynamic> json) {
    final countsJson = (json['counts'] as Map<String, dynamic>?) ?? {};
    final overdueRaw = (json['overdueTasks'] as List<dynamic>?) ?? [];
    final upcomingRaw = (json['upcomingTasks'] as List<dynamic>?) ?? [];

    return TaskSummaryModel(
      counts: TaskSummaryCounts.fromJson(countsJson),
      overdueTasks: overdueRaw
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      upcomingTasks: upcomingRaw
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
