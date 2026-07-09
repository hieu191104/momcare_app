import 'dart:async';

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

/// Mock implementation của AuthRepository
/// Dùng để phát triển UI trước khi backend API sẵn sàng
/// Thay thế bằng [AuthRepositoryImpl] khi kết nối API thật
class MockAuthRepository implements AuthRepository {
  // Giả lập database người dùng
  static const _mockUsers = [
    {
      'email': 'test@momcare.vn',
      'password': '123456',
      'id': 'usr_001',
      'fullName': 'Nguyễn Thị Lan',
      'phoneNumber': '0901234567',
      'token': 'mock_jwt_token_abc123',
    },
  ];

  UserEntity? _currentUser;

  @override
  Future<UserEntity> login({
    required String email,
    required String password,
  }) async {
    // Giả lập network delay
    await Future.delayed(const Duration(milliseconds: 1500));

    final match = _mockUsers.where(
      (u) => u['email'] == email.trim() && u['password'] == password,
    );

    if (match.isEmpty) {
      throw Exception('Email hoặc mật khẩu không đúng. Vui lòng thử lại.');
    }

    final userData = match.first;
    _currentUser = UserEntity(
      id: userData['id']!,
      email: userData['email']!,
      firstName: userData['fullName']!.split(' ').first,
      lastName: userData['fullName']!.split(' ').last,
      phoneNumber: userData['phoneNumber'],
      accessToken: userData['token']!,
      refreshToken: userData['token']!,
    );

    return _currentUser!;
  }

  @override
  Future<UserEntity> register({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
  }) async {
    // Giả lập network delay
    await Future.delayed(const Duration(milliseconds: 2000));

    // Kiểm tra email đã tồn tại
    final exists = _mockUsers.any((u) => u['email'] == email.trim());
    if (exists) {
      throw Exception('Email này đã được đăng ký. Vui lòng dùng email khác.');
    }

    // Tạo user mới
    _currentUser = UserEntity(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      email: email.trim(),
      firstName: fullName.trim().split(' ').first,
      lastName: fullName.trim().split(' ').last,
      phoneNumber: phoneNumber.trim(),
      accessToken: 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
      refreshToken: 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
    );

    return _currentUser!;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = null;
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _currentUser;
  }

  @override
  Future<void> forgotPassword(String email) async {
    await Future.delayed(const Duration(milliseconds: 1000));
  }

  @override
  Future<void> resetPassword(String email, String token, String newPassword, String confirmNewPassword) async {
    await Future.delayed(const Duration(milliseconds: 1000));
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword, String confirmNewPassword) async {
    await Future.delayed(const Duration(milliseconds: 1000));
  }
}
