import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/models/user_model.dart';

class ProfileRepository {
  final Dio _dio;

  const ProfileRepository({required Dio dio}) : _dio = dio;

  Future<UserModel> getProfile() async {
    try {
      final response = await _dio.get(ApiConstants.profile);
      final data = response.data['data'] as Map<String, dynamic>;
      return UserModel.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<UserModel> updateProfile({
    required String name,
    required String email,
  }) async {
    try {
      final response = await _dio.put(
        ApiConstants.profile,
        data: {
          'name': name.trim(),
          'email': email.trim(),
        },
      );
      final data = response.data['data'] as Map<String, dynamic>;
      return UserModel.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _dio.patch(
        ApiConstants.changePassword,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      return (response.data['message'] as String?) ??
          'Password updated successfully. Please sign in again.';
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
