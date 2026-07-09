import 'package:equatable/equatable.dart';
import '../../../../domain/entities/user_entity.dart';

/// Trạng thái của Authentication
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Trạng thái khởi tạo — chưa thực hiện action nào
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Đang loading (gọi API)
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Đăng nhập / đăng ký thành công
class AuthSuccess extends AuthState {
  final UserEntity user;
  final String message;

  const AuthSuccess({required this.user, required this.message});

  @override
  List<Object?> get props => [user, message];
}

/// Xảy ra lỗi
class AuthError extends AuthState {
  final String message;

  const AuthError({required this.message});

  @override
  List<Object?> get props => [message];
}

class AuthRegisterSuccess extends AuthState {
  const AuthRegisterSuccess();
}

/// Đăng nhập thành công nhưng chưa hoàn thành onboarding
class AuthNeedsOnboarding extends AuthState {
  final UserEntity user;
  const AuthNeedsOnboarding({required this.user});

  @override
  List<Object?> get props => [user];
}
