import 'package:equatable/equatable.dart';

/// Domain Entity cho User — map voi UserResponse tu API
class UserEntity extends Equatable {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? profileUrl;
  final bool isActive;
  final String accessToken;
  final String refreshToken;
  final bool onboardingCompleted;

  const UserEntity({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    this.profileUrl,
    this.isActive = true,
    required this.accessToken,
    required this.refreshToken,
    this.onboardingCompleted = false,
  });

  String get fullName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [
        id, firstName, lastName, email,
        phoneNumber, profileUrl, isActive,
        accessToken, refreshToken, onboardingCompleted,
      ];
}
