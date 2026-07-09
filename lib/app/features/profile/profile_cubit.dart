import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../data/repositories/profile_repository_impl.dart';

// ── States ──────────────────────────────────────────────────

abstract class ProfileState {
  const ProfileState();
}

class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

class ProfileLoaded extends ProfileState {
  final ProfileModel profile;
  const ProfileLoaded(this.profile);
}

class ProfileUpdating extends ProfileState {
  final ProfileModel profile;
  const ProfileUpdating(this.profile);
}

class ProfileUpdated extends ProfileState {
  final ProfileModel profile;
  final String? message;
  const ProfileUpdated(this.profile, {this.message});
}

class ProfileError extends ProfileState {
  final String message;
  const ProfileError(this.message);
}

// ── Cubit ────────────────────────────────────────────────────

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepositoryImpl _repository;
  final TokenStorage _tokenStorage;

  ProfileCubit(this._repository, this._tokenStorage) : super(ProfileInitial());

  Future<void> loadProfile() async {
    emit(ProfileLoading());
    try {
      final profile = await _repository.getProfile();
      if (profile.babyId != null && profile.babyId!.isNotEmpty) {
        await _tokenStorage.saveBabyId(profile.babyId!);
      }
      emit(ProfileLoaded(profile));
    } catch (e) {
      emit(ProfileError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> updateProfile(UpdateProfileRequest request) async {
    final currentState = state;
    ProfileModel? currentProfile;
    if (currentState is ProfileLoaded) currentProfile = currentState.profile;
    if (currentState is ProfileUpdated) currentProfile = currentState.profile;

    if (currentProfile != null) {
      emit(ProfileUpdating(currentProfile));
    }

    try {
      final updated = await _repository.updateProfile(request);

      // Cập nhật local storage
      await _tokenStorage.updateProfile(
        firstName: updated.firstName,
        lastName: updated.lastName,
        phoneNumber: updated.phoneNumber,
        currentStage: updated.currentStage,
      );

      if (updated.babyId != null && updated.babyId!.isNotEmpty) {
        await _tokenStorage.saveBabyId(updated.babyId!);
      } else {
        await _tokenStorage.saveBabyId('');
      }

      emit(ProfileUpdated(updated, message: 'Cập nhật thành công!'));
    } catch (e) {
      if (currentProfile != null) {
        emit(ProfileLoaded(currentProfile));
      }
      emit(ProfileError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> updateAvatar(String profileUrl) async {
    final currentState = state;
    ProfileModel? currentProfile;
    if (currentState is ProfileLoaded) currentProfile = currentState.profile;
    if (currentState is ProfileUpdated) currentProfile = currentState.profile;

    if (currentProfile != null) {
      emit(ProfileUpdating(currentProfile));
    }

    try {
      final updated = await _repository.updateAvatar(profileUrl);
      emit(ProfileUpdated(updated, message: 'Cập nhật ảnh đại diện thành công!'));
    } catch (e) {
      if (currentProfile != null) {
        emit(ProfileLoaded(currentProfile));
      }
      emit(ProfileError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
