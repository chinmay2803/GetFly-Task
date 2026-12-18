import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  const ApiException({
    required this.message,
    this.statusCode,
    this.isNetworkError = false,
  });

  bool get isUnauthorized => statusCode == 401;

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message:
              'Connection timed out. Please check your network and try again.',
          isNetworkError: true,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'Cannot reach the server. Check your internet connection or ensure the backend is running.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final data = error.response?.data;
        String message = 'Something went wrong. Please try again.';

        if (data is Map<String, dynamic> && data['message'] is String) {
          message = data['message'] as String;
        } else if (statusCode == 401) {
          message = 'Your session has expired. Please sign in again.';
        } else if (statusCode == 403) {
          message = 'You do not have permission to perform this action.';
        } else if (statusCode == 404) {
          message = 'Requested resource was not found.';
        } else if (statusCode == 429) {
          message = 'Too many attempts. Please wait a moment and try again.';
        } else if (statusCode != null && statusCode >= 500) {
          message = 'Server error occurred. Please try again later.';
        }

        return ApiException(
          message: message,
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return const ApiException(message: 'Request was cancelled.');
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'Secure connection failed due to an invalid certificate.',
          isNetworkError: true,
        );
      case DioExceptionType.unknown:
        return const ApiException(
          message: 'Network unavailable. Please check your connection.',
          isNetworkError: true,
        );
    }
  }

  @override
  String toString() => message;
}
