import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../data/repositories/family_repository_impl.dart';
import '../../../../data/repositories/tracking_repository_impl.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../data/models/family_models.dart';
import '../../../../data/models/mom_health_models.dart';
import '../../../../domain/entities/tracking_entities.dart';

// ── States ───────────────────────────────────────────────────

abstract class FamilyDashboardState extends Equatable {
  const FamilyDashboardState();

  @override
  List<Object?> get props => [];
}

class FamilyDashboardInitial extends FamilyDashboardState {
  const FamilyDashboardInitial();
}

class FamilyDashboardLoading extends FamilyDashboardState {
  const FamilyDashboardLoading();
}

class FamilyDashboardLoaded extends FamilyDashboardState {
  final FamilyMoodModel? mood;
  final List<FamilyReminderModel>? reminders;
  final FamilyBabySummaryResponse? babySummary;
  final MomHealthSummaryModel? postpartumHealth;
  final List<FeedingLogEntity>? feedings;
  final List<SleepLogEntity>? sleepLogs;
  final List<SolidFoodLogEntity>? solidFoods;
  final List<WeightLogEntity>? weights;
  final String? moodError;
  final String? remindersError;
  final String? babySummaryError;
  final String? postpartumHealthError;

  const FamilyDashboardLoaded({
    this.mood,
    this.reminders,
    this.babySummary,
    this.postpartumHealth,
    this.feedings,
    this.sleepLogs,
    this.solidFoods,
    this.weights,
    this.moodError,
    this.remindersError,
    this.babySummaryError,
    this.postpartumHealthError,
  });

  FamilyDashboardLoaded copyWith({
    FamilyMoodModel? mood,
    List<FamilyReminderModel>? reminders,
    FamilyBabySummaryResponse? babySummary,
    MomHealthSummaryModel? postpartumHealth,
    List<FeedingLogEntity>? feedings,
    List<SleepLogEntity>? sleepLogs,
    List<SolidFoodLogEntity>? solidFoods,
    List<WeightLogEntity>? weights,
    String? moodError,
    String? remindersError,
    String? babySummaryError,
    String? postpartumHealthError,
    bool clearMoodError = false,
    bool clearRemindersError = false,
    bool clearBabySummaryError = false,
    bool clearPostpartumHealthError = false,
  }) {
    return FamilyDashboardLoaded(
      mood: mood ?? this.mood,
      reminders: reminders ?? this.reminders,
      babySummary: babySummary ?? this.babySummary,
      postpartumHealth: postpartumHealth ?? this.postpartumHealth,
      feedings: feedings ?? this.feedings,
      sleepLogs: sleepLogs ?? this.sleepLogs,
      solidFoods: solidFoods ?? this.solidFoods,
      weights: weights ?? this.weights,
      moodError: clearMoodError ? null : (moodError ?? this.moodError),
      remindersError: clearRemindersError ? null : (remindersError ?? this.remindersError),
      babySummaryError: clearBabySummaryError ? null : (babySummaryError ?? this.babySummaryError),
      postpartumHealthError: clearPostpartumHealthError ? null : (postpartumHealthError ?? this.postpartumHealthError),
    );
  }

  @override
  List<Object?> get props => [
        mood,
        reminders,
        babySummary,
        postpartumHealth,
        feedings,
        sleepLogs,
        solidFoods,
        weights,
        moodError,
        remindersError,
        babySummaryError,
        postpartumHealthError,
      ];
}

class FamilyDashboardError extends FamilyDashboardState {
  final String message;
  const FamilyDashboardError(this.message);

  @override
  List<Object?> get props => [message];
}

class FamilyDashboardUnauthorized extends FamilyDashboardState {
  final String message;
  const FamilyDashboardUnauthorized(this.message);

  @override
  List<Object?> get props => [message];
}

// ── Cubit ────────────────────────────────────────────────────

class FamilyDashboardCubit extends Cubit<FamilyDashboardState> {
  final FamilyRepositoryImpl _familyRepository;
  final TokenStorage _tokenStorage;
  final TrackingRepositoryImpl _trackingRepository;
  Timer? _refreshTimer;

  FamilyDashboardCubit(this._familyRepository, this._tokenStorage, this._trackingRepository)
      : super(const FamilyDashboardLoaded());

  Future<void> loadDashboardData({bool isSilent = false}) async {
    FamilyDashboardLoaded currentState;
    if (state is FamilyDashboardLoaded) {
      currentState = state as FamilyDashboardLoaded;
    } else {
      currentState = const FamilyDashboardLoaded();
    }

    // Reset error messages and show progress indicators inside cards
    emit(currentState.copyWith(
      moodError: null,
      remindersError: null,
      babySummaryError: null,
      postpartumHealthError: null,
      clearMoodError: true,
      clearRemindersError: true,
      clearBabySummaryError: true,
      clearPostpartumHealthError: true,
    ));

    final originalPermissions = _tokenStorage.isFamilySession
        ? _tokenStorage.familyPermissions
        : _tokenStorage.linkedFamilyPermissions;

    final List<String> updatedPermissions = List.from(originalPermissions);

    Future<void> updateStoredPermissions() async {
      if (_tokenStorage.isFamilySession) {
        await _tokenStorage.saveFamilySession(
          accessToken: _tokenStorage.accessToken ?? '',
          refreshToken: _tokenStorage.refreshToken ?? '',
          familyDisplayName: _tokenStorage.familyDisplayName ?? '',
          motherFullName: _tokenStorage.motherFullName ?? '',
          relationship: _tokenStorage.familyRelationship ?? '',
          permissions: updatedPermissions,
        );
      } else {
        await _tokenStorage.saveLinkedFamilySession(
          accessToken: _tokenStorage.familyAccessToken ?? '',
          refreshToken: _tokenStorage.familyRefreshToken ?? '',
          familyDisplayName: _tokenStorage.linkedFamilyDisplayName ?? '',
          motherFullName: _tokenStorage.linkedMotherFullName ?? '',
          relationship: _tokenStorage.linkedFamilyRelationship ?? '',
          permissions: updatedPermissions,
        );
      }
    }

    bool checkAndHandleRevocation(String errMsg) {
      final isRevoked = errMsg.contains('quyền truy cập không hợp lệ') ||
                        errMsg.contains('bị thu hồi') ||
                        errMsg.contains('hủy') ||
                        errMsg.contains('không tìm thấy kết nối') ||
                        errMsg.contains('không có quyền') ||
                        errMsg.contains('unauthorized') ||
                        errMsg.contains('forbidden') ||
                        errMsg.contains('401') ||
                        errMsg.contains('403');
      if (isRevoked) {
        if (!isClosed) {
          emit(FamilyDashboardUnauthorized(errMsg));
        }
        return true;
      }
      return false;
    }

    // 1. Mood
    _familyRepository.getFamilyMoodAnalysis().then((value) {
      if (!updatedPermissions.contains('viewMood')) {
        updatedPermissions.add('viewMood');
        updateStoredPermissions();
      }
      if (!isClosed && state is FamilyDashboardLoaded) {
        emit((state as FamilyDashboardLoaded).copyWith(mood: value, clearMoodError: true));
      }
    }).catchError((err) {
      final errMsg = err.toString().replaceAll('Exception: ', '');
      if (checkAndHandleRevocation(errMsg)) return;
      final isPermissionDenied = errMsg.contains('chưa cho phép') || 
                                 errMsg.contains('chưa cấp quyền') || 
                                 errMsg.contains('quyền truy cập không hợp lệ') ||
                                 errMsg.contains('bị thu hồi');
      if (isPermissionDenied) {
        if (updatedPermissions.contains('viewMood')) {
          updatedPermissions.remove('viewMood');
          updateStoredPermissions();
        }
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(moodError: 'Mẹ chưa cấp quyền xem tâm trạng.'));
        }
      } else {
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(moodError: errMsg));
        }
      }
    });

    // 2. Reminders
    _familyRepository.getFamilyReminders().then((value) {
      if (!updatedPermissions.contains('viewAppointments')) {
        updatedPermissions.add('viewAppointments');
        updateStoredPermissions();
      }
      if (!isClosed && state is FamilyDashboardLoaded) {
        emit((state as FamilyDashboardLoaded).copyWith(reminders: value, clearRemindersError: true));
      }
    }).catchError((err) {
      final errMsg = err.toString().replaceAll('Exception: ', '');
      if (checkAndHandleRevocation(errMsg)) return;
      final isPermissionDenied = errMsg.contains('chưa cho phép') || 
                                 errMsg.contains('chưa cấp quyền') || 
                                 errMsg.contains('quyền truy cập không hợp lệ') ||
                                 errMsg.contains('bị thu hồi');
      if (isPermissionDenied) {
        if (updatedPermissions.contains('viewAppointments')) {
          updatedPermissions.remove('viewAppointments');
          updateStoredPermissions();
        }
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(remindersError: 'Mẹ chưa cấp quyền xem lịch hẹn.'));
        }
      } else {
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(remindersError: errMsg));
        }
      }
    });

    // 3. Baby Summary
    _familyRepository.getFamilyBabySummary().then((value) async {
      if (!updatedPermissions.contains('viewBabyTracking')) {
        updatedPermissions.add('viewBabyTracking');
        updateStoredPermissions();
      }

      List<FeedingLogEntity>? feedings;
      List<SleepLogEntity>? sleepLogs;
      List<SolidFoodLogEntity>? solidFoods;
      List<WeightLogEntity>? weights;

      final babyId = value.babyId;
      if (babyId != null && babyId.isNotEmpty) {
        try {
          final results = await Future.wait([
            _trackingRepository.getFeedings(babyId, useFamilyToken: true),
            _trackingRepository.getSleepLogs(babyId, useFamilyToken: true),
            _trackingRepository.getSolidFoods(babyId, useFamilyToken: true),
            _trackingRepository.getWeights(babyId, useFamilyToken: true),
          ]);
          feedings = results[0] as List<FeedingLogEntity>;
          sleepLogs = results[1] as List<SleepLogEntity>;
          solidFoods = results[2] as List<SolidFoodLogEntity>;
          weights = results[3] as List<WeightLogEntity>;
        } catch (e) {
          // ignore or log
        }
      }

      if (!isClosed && state is FamilyDashboardLoaded) {
        emit((state as FamilyDashboardLoaded).copyWith(
          babySummary: value,
          feedings: feedings,
          sleepLogs: sleepLogs,
          solidFoods: solidFoods,
          weights: weights,
          clearBabySummaryError: true,
        ));
      }
    }).catchError((err) {
      final errMsg = err.toString().replaceAll('Exception: ', '');
      if (checkAndHandleRevocation(errMsg)) return;
      final isPermissionDenied = errMsg.contains('chưa cho phép') || 
                                 errMsg.contains('chưa cấp quyền') || 
                                 errMsg.contains('quyền truy cập không hợp lệ') ||
                                 errMsg.contains('bị thu hồi');
      if (isPermissionDenied) {
        if (updatedPermissions.contains('viewBabyTracking')) {
          updatedPermissions.remove('viewBabyTracking');
          updateStoredPermissions();
        }
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(
            babySummaryError: 'Mẹ chưa cấp quyền xem nhật ký bé.',
            feedings: null,
            sleepLogs: null,
            solidFoods: null,
            weights: null,
          ));
        }
      } else {
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(
            babySummaryError: errMsg,
            feedings: null,
            sleepLogs: null,
            solidFoods: null,
            weights: null,
          ));
        }
      }
    });

    // 4. Postpartum Health
    _familyRepository.getFamilyPostpartumHealth().then((value) {
      if (!updatedPermissions.contains('viewPostpartumHealth')) {
        updatedPermissions.add('viewPostpartumHealth');
        updateStoredPermissions();
      }
      if (!isClosed && state is FamilyDashboardLoaded) {
        emit((state as FamilyDashboardLoaded).copyWith(postpartumHealth: value, clearPostpartumHealthError: true));
      }
    }).catchError((err) {
      final errMsg = err.toString().replaceAll('Exception: ', '');
      if (checkAndHandleRevocation(errMsg)) return;
      final isPermissionDenied = errMsg.contains('chưa cho phép') || 
                                 errMsg.contains('chưa cấp quyền') || 
                                 errMsg.contains('quyền truy cập không hợp lệ') ||
                                 errMsg.contains('bị thu hồi');
      if (isPermissionDenied) {
        if (updatedPermissions.contains('viewPostpartumHealth')) {
          updatedPermissions.remove('viewPostpartumHealth');
          updateStoredPermissions();
        }
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(postpartumHealthError: 'Mẹ chưa cấp quyền xem sức khỏe sau sinh.'));
        }
      } else {
        if (!isClosed && state is FamilyDashboardLoaded) {
          emit((state as FamilyDashboardLoaded).copyWith(postpartumHealthError: errMsg));
        }
      }
    });
  }

  void startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (!isClosed) {
        loadDashboardData(isSilent: true);
      }
    });
  }

  void stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  Future<void> selfRevokeAndLogout() async {
    try {
      await _familyRepository.selfRevokeGrant();
    } catch (e) {
      // ignore
    }
    await _tokenStorage.clearFamilySession();
    await _tokenStorage.clearLinkedFamilySession();
  }

  Future<void> logout() async {
    await _tokenStorage.clearFamilySession();
  }

  @override
  Future<void> close() {
    _refreshTimer?.cancel();
    return super.close();
  }
}
