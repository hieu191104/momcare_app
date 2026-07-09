import '../entities/user_entity.dart';

/// Abstract repository — định nghĩa contract mà Data layer phải implement
abstract class AuthRepository {
  /// Đăng nhập bằng email + password
  Future<UserEntity> login({
    required String email,
    required String password,
  });

  /// Đăng ký tài khoản mới
  Future<UserEntity> register({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  });

  /// Đăng xuất
  Future<void> logout();

  /// Lấy user hiện tại từ local storage (nếu có)
  Future<UserEntity?> getCurrentUser();

  /// Yêu cầu OTP đặt lại mật khẩu
  Future<void> forgotPassword(String email);

  /// Đặt lại mật khẩu với OTP
  Future<void> resetPassword(String email, String token, String newPassword, String confirmNewPassword);

  /// Đổi mật khẩu (khi đã đăng nhập)
  Future<void> changePassword(String currentPassword, String newPassword, String confirmNewPassword);
}
