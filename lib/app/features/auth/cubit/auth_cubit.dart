import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/repositories/auth_repository_impl.dart';
import 'auth_state.dart';

/// Auth Cubit — dieu phoi toan bo logic Authentication
class AuthCubit extends Cubit<AuthState> {
  final AuthRepositoryImpl _authRepo;

  AuthCubit(this._authRepo) : super(const AuthInitial());

  /// Dang nhap voi userName + password
  Future<void> login({
    required String userName,
    required String password,
  }) async {
    if (userName.trim().isEmpty) {
      emit(const AuthError(message: 'Vui lòng nhập tên đăng nhập.'));
      return;
    }
    if (password.isEmpty) {
      emit(const AuthError(message: 'Vui lòng nhập mật khẩu.'));
      return;
    }
    if (password.length < 6) {
      emit(const AuthError(message: 'Mật khẩu phải có ít nhất 6 ký tự.'));
      return;
    }

    emit(const AuthLoading());

    try {
      final user = await _authRepo.login(
        email: userName,
        password: password,
      );
      if (!user.onboardingCompleted) {
        emit(AuthNeedsOnboarding(user: user));
      } else {
        emit(AuthSuccess(
          user: user,
          message: 'Chào mừng trở lại, ${user.fullName}! 💕',
        ));
      }
    } catch (e) {
      emit(AuthError(message: e.toString().replaceAll('Exception: ', '')));
    }
  }

  /// Dang nhap voi Google
  Future<void> loginWithGoogle() async {
    emit(const AuthLoading());
    try {
      final user = await _authRepo.loginWithGoogle();
      if (!user.onboardingCompleted) {
        emit(AuthNeedsOnboarding(user: user));
      } else {
        emit(AuthSuccess(
          user: user,
          message: 'Chào mừng trở lại, ${user.fullName}! 💕',
        ));
      }
    } catch (e) {
      emit(AuthError(message: e.toString().replaceAll('Exception: ', '')));
    }
  }

  /// Dang ky → tu dong dang nhap → chuyen den Onboarding
  Future<void> registerFull({
    required String firstName,
    required String lastName,
    required String email,
    required String userName,
    required String password,
    required String confirmPassword,
    String? phoneNumber,
  }) async {
    if (firstName.trim().isEmpty) {
      emit(const AuthError(message: 'Vui lòng nhập họ.'));
      return;
    }
    if (lastName.trim().isEmpty) {
      emit(const AuthError(message: 'Vui lòng nhập tên.'));
      return;
    }
    if (email.trim().isEmpty ||
        !RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$')
            .hasMatch(email.trim())) {
      emit(const AuthError(message: 'Email không hợp lệ.'));
      return;
    }
    if (userName.trim().isEmpty) {
      emit(const AuthError(message: 'Vui lòng nhập tên đăng nhập.'));
      return;
    }
    if (password.length < 6) {
      emit(const AuthError(message: 'Mật khẩu phải có ít nhất 6 ký tự.'));
      return;
    }
    if (password != confirmPassword) {
      emit(const AuthError(message: 'Mật khẩu xác nhận không khớp.'));
      return;
    }

    emit(const AuthLoading());

    try {
      // Bước 1: Đăng ký
      await _authRepo.registerFull(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        userName: userName.trim(),
        password: password,
        confirmPassword: confirmPassword,
        phoneNumber: phoneNumber,
      );

      // Bước 2: Tự động đăng nhập
      final user = await _authRepo.login(
        email: userName.trim(),
        password: password,
      );

      // Bước 3: Điều hướng đến Onboarding
      emit(AuthNeedsOnboarding(user: user));
    } catch (e) {
      emit(AuthError(message: e.toString().replaceAll('Exception: ', '')));
    }
  }

  /// Reset ve trang thai ban dau
  void reset() => emit(const AuthInitial());
}
