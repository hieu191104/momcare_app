import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

/// Use Case: Đăng ký tài khoản mới
class RegisterUseCase {
  final AuthRepository _repository;

  const RegisterUseCase(this._repository);

  Future<UserEntity> call({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  }) {
    return _repository.register(
      email: email,
      password: password,
      fullName: fullName,
      phoneNumber: phoneNumber,
    );
  }
}
