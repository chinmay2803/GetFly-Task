import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return ProfileRepository(dio: dioClient.dio);
});

class ProfileActionState {
  final bool isLoading;
  final String? errorMessage;

  const ProfileActionState({
    this.isLoading = false,
    this.errorMessage,
  });
}

class ProfileNotifier extends StateNotifier<ProfileActionState> {
  final ProfileRepository _repository;
  final Ref _ref;

  ProfileNotifier(this._repository, this._ref)
      : super(const ProfileActionState());

  Future<bool> updateProfile({
    required String name,
    required String email,
  }) async {
    state = const ProfileActionState(isLoading: true);
    try {
      final updatedUser = await _repository.updateProfile(
        name: name,
        email: email,
      );
      _ref.read(authProvider.notifier).updateUser(updatedUser);
      state = const ProfileActionState(isLoading: false);
      return true;
    } on ApiException catch (e) {
      state = ProfileActionState(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = const ProfileActionState(
        isLoading: false,
        errorMessage: 'Failed to update profile.',
      );
      return false;
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    state = const ProfileActionState(isLoading: true);
    try {
      final message = await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      state = const ProfileActionState(isLoading: false);
      return message;
    } on ApiException catch (e) {
      state = ProfileActionState(isLoading: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = const ProfileActionState(
        isLoading: false,
        errorMessage: 'Failed to update password.',
      );
      return null;
    }
  }
}

final profileNotifierProvider =
    StateNotifierProvider<ProfileNotifier, ProfileActionState>((ref) {
  final repo = ref.watch(profileRepositoryProvider);
  return ProfileNotifier(repo, ref);
});
