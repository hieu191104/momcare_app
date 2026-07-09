import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';

class ProfileModel {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? profileUrl;
  final String? currentStage;
  final bool? onboardingCompleted;
  final String? babyId;

  const ProfileModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    this.profileUrl,
    this.currentStage,
    this.onboardingCompleted,
    this.babyId,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) => ProfileModel(
        id: (json['id'] ?? json['Id'] ?? '').toString(),
        firstName: (json['firstName'] ?? json['FirstName'] ?? '').toString(),
        lastName: (json['lastName'] ?? json['LastName'] ?? '').toString(),
        email: (json['email'] ?? json['Email'] ?? '').toString(),
        phoneNumber: (json['phoneNumber'] ?? json['PhoneNumber'])?.toString(),
        profileUrl: (json['profileUrl'] ?? json['ProfileUrl'])?.toString(),
        currentStage: (json['currentStage'] ?? json['CurrentStage'])?.toString(),
        onboardingCompleted:
            json['onboardingCompleted'] as bool? ?? json['OnboardingCompleted'] as bool?,
        babyId: (json['babyId'] ?? json['BabyId'])?.toString(),
      );
}

class UpdateProfileRequest {
  final String? firstName;
  final String? lastName;
  final String? phoneNumber;
  final String? currentStage;
  final String? profileUrl;
  final DateTime? lastPeriodDate;
  final DateTime? expectedDueDate;
  final int? currentPregnancyWeek;
  final String? babyName;
  final String? babyGender;
  final DateTime? babyBirthDate;

  const UpdateProfileRequest({
    this.firstName,
    this.lastName,
    this.phoneNumber,
    this.currentStage,
    this.profileUrl,
    this.lastPeriodDate,
    this.expectedDueDate,
    this.currentPregnancyWeek,
    this.babyName,
    this.babyGender,
    this.babyBirthDate,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (firstName != null) map['firstName'] = firstName;
    if (lastName != null) map['lastName'] = lastName;
    if (phoneNumber != null) map['phoneNumber'] = phoneNumber;
    if (currentStage != null) map['currentStage'] = currentStage;
    if (profileUrl != null) map['profileUrl'] = profileUrl;
    if (lastPeriodDate != null) map['lastPeriodDate'] = lastPeriodDate!.toIso8601String();
    if (expectedDueDate != null) map['expectedDueDate'] = expectedDueDate!.toIso8601String();
    if (currentPregnancyWeek != null) map['currentPregnancyWeek'] = currentPregnancyWeek;
    if (babyName != null) map['babyName'] = babyName;
    if (babyGender != null) map['babyGender'] = babyGender;
    if (babyBirthDate != null) map['babyBirthDate'] = babyBirthDate!.toIso8601String();
    return map;
  }
}

class ProfileRepositoryImpl {
  final ApiClient _apiClient;

  ProfileRepositoryImpl(this._apiClient);

  Future<ProfileModel> getProfile() async {
    try {
      final response = await _apiClient.get(
        ApiConstants.profile,
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      Map<String, dynamic> payload;
      if (data is Map<String, dynamic> && data['data'] is Map) {
        payload = data['data'] as Map<String, dynamic>;
      } else {
        payload = data as Map<String, dynamic>;
      }
      return ProfileModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<ProfileModel> updateProfile(UpdateProfileRequest request) async {
    try {
      final response = await _apiClient.put(
        ApiConstants.profile,
        data: request.toJson(),
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      Map<String, dynamic> payload;
      if (data is Map<String, dynamic> && data['data'] is Map) {
        payload = data['data'] as Map<String, dynamic>;
      } else {
        payload = data as Map<String, dynamic>;
      }
      return ProfileModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }

  Future<ProfileModel> updateAvatar(String profileUrl) async {
    try {
      final response = await _apiClient.patch(
        '${ApiConstants.profile}/avatar',
        data: {'profileUrl': profileUrl},
        requireAuth: true,
      );
      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }
      Map<String, dynamic> payload;
      if (data is Map<String, dynamic> && data['data'] is Map) {
        payload = data['data'] as Map<String, dynamic>;
      } else {
        payload = data as Map<String, dynamic>;
      }
      return ProfileModel.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    }
  }
}
