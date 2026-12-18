import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../models/task_model.dart';

class TaskRepository {
  final Dio _dio;

  const TaskRepository({required Dio dio}) : _dio = dio;

  Future<TaskSummaryModel> getSummary() async {
    try {
      final response = await _dio.get(ApiConstants.taskSummary);
      final data = response.data['data'] as Map<String, dynamic>;
      return TaskSummaryModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PaginatedTasksResult> getTasks({
    String search = '',
    TaskStatusFilter status = TaskStatusFilter.all,
    TaskPriority? priority,
    TaskSortBy sortBy = TaskSortBy.dueDate,
    bool sortAscending = true,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'status': status.apiValue,
        'sortBy': sortBy.apiValue,
        'sortOrder': sortAscending ? 'asc' : 'desc',
        'page': page,
        'limit': limit,
      };
      if (search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (priority != null) {
        queryParams['priority'] = priority.label;
      }

      final response = await _dio.get(
        ApiConstants.tasks,
        queryParameters: queryParams,
      );
      final data = response.data['data'] as Map<String, dynamic>;
      final rawTasks = (data['tasks'] as List<dynamic>?) ?? [];
      final paginationJson =
          (data['pagination'] as Map<String, dynamic>?) ?? {};

      return PaginatedTasksResult(
        tasks: rawTasks
            .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
            .toList(),
        pagination: TaskPagination.fromJson(paginationJson),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<TaskModel> getTaskById(String id) async {
    try {
      final response = await _dio.get(ApiConstants.taskById(id));
      final data = response.data['data'] as Map<String, dynamic>;
      return TaskModel.fromJson(data['task'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<TaskModel> createTask({
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.tasks,
        data: {
          'title': title.trim(),
          'description': description.trim(),
          'priority': priority.label,
          'dueDate': dueDate.toUtc().toIso8601String(),
        },
      );
      final data = response.data['data'] as Map<String, dynamic>;
      return TaskModel.fromJson(data['task'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<TaskModel> updateTask({
    required String id,
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
  }) async {
    try {
      final response = await _dio.put(
        ApiConstants.taskById(id),
        data: {
          'title': title.trim(),
          'description': description.trim(),
          'priority': priority.label,
          'dueDate': dueDate.toUtc().toIso8601String(),
        },
      );
      final data = response.data['data'] as Map<String, dynamic>;
      return TaskModel.fromJson(data['task'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<TaskModel> completeTask(String id) async {
    try {
      final response = await _dio.patch(ApiConstants.completeTask(id));
      final data = response.data['data'] as Map<String, dynamic>;
      return TaskModel.fromJson(data['task'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<TaskModel> reopenTask(String id) async {
    try {
      final response = await _dio.patch(ApiConstants.reopenTask(id));
      final data = response.data['data'] as Map<String, dynamic>;
      return TaskModel.fromJson(data['task'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      await _dio.delete(ApiConstants.taskById(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
