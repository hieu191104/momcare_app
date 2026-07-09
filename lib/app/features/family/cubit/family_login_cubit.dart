import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../data/repositories/family_repository_impl.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../data/models/family_models.dart';

// ── States ───────────────────────────────────────────────────

abstract class FamilyLoginState extends Equatable {
  const FamilyLoginState();

  @override
  List<Object?> get props => [];
}

class FamilyLoginInitial extends FamilyLoginState {
  const FamilyLoginInitial();
}

class FamilyLoginLoading extends FamilyLoginState {
  const FamilyLoginLoading();
}

class FamilyLoginSuccess extends FamilyLoginState {
  final FamilyLoginResponseModel loginResponse;
  const FamilyLoginSuccess(this.loginResponse);

  @override
  List<Object?> get props => [loginResponse];
}

class FamilyLoginError extends FamilyLoginState {
  final String message;
  const FamilyLoginError(this.message);

  @override
  List<Object?> get props => [message];
}

// ── Cubit ────────────────────────────────────────────────────

class FamilyLoginCubit extends Cubit<FamilyLoginState> {
  final FamilyRepositoryImpl _familyRepository;
  final TokenStorage _tokenStorage;

  FamilyLoginCubit(this._familyRepository, this._tokenStorage)
      : super(const FamilyLoginInitial());

  Future<void> loginFamily(String code) async {
    final cleanCode = code.trim();
    if (cleanCode.isEmpty) {
      emit(const FamilyLoginError('Vui lòng nhập mã truy cập.'));
      return;
    }
    if (cleanCode.length != 6) {
      emit(const FamilyLoginError('Mã truy cập phải gồm đúng 6 ký tự.'));
      return;
    }

    emit(const FamilyLoginLoading());

    try {
      final response = await _familyRepository.loginFamily(cleanCode);
      
      // Map permissions object to a string list for storing in SharedPreferences
      final List<String> activePermissions = [];
      if (response.permissions.viewMood) activePermissions.add('viewMood');
      if (response.permissions.viewAppointments) activePermissions.add('viewAppointments');
      if (response.permissions.viewBabyTracking) activePermissions.add('viewBabyTracking');
      if (response.permissions.viewPostpartumHealth) activePermissions.add('viewPostpartumHealth');

      // Save family session
      await _tokenStorage.saveFamilySession(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        familyDisplayName: response.familyDisplayName,
        motherFullName: response.motherFullName,
        relationship: response.relationship,
        permissions: activePermissions,
      );

      emit(FamilyLoginSuccess(response));
    } catch (e) {
      emit(FamilyLoginError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  void reset() => emit(const FamilyLoginInitial());
}
