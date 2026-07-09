import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

/// Use Case: Đăng nhập
/// Single Responsibility — chỉ làm đúng một việc
class LoginUseCase {
  final AuthRepository _repository;

  const LoginUseCase(this._repository);

  Future<UserEntity> call({
    required String email,
    required String password,
  }) {
    return _repository.login(email: email, password: password);
  }
}
