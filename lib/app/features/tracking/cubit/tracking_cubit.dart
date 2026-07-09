import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/app_event_bus.dart';
import '../../../../data/repositories/tracking_repository_impl.dart';
import 'tracking_state.dart';

/// Cubit quan ly toan bo Tracking feature
class TrackingCubit extends Cubit<TrackingState> {
  final TrackingRepositoryImpl _repository;
  final String babyId;
  StreamSubscription? _eventSubscription;

  TrackingCubit({
    required TrackingRepositoryImpl repository,
    required this.babyId,
  })  : _repository = repository,
        super(const TrackingInitial()) {
    _eventSubscription = AppEventBus().onEvent.listen((event) {
      if (event is TrackingUpdatedEvent) {
        loadAll();
      }
    });
  }

  TrackingLoaded get _currentData {
    final s = state;
    if (s is TrackingLoaded) return s;
    if (s is TrackingActionLoading) return s.current;
    if (s is TrackingActionSuccess) return s.data;
    if (s is TrackingError && s.current != null) return s.current!;
    return const TrackingLoaded();
  }

  /// Load tat ca du lieu cua be hom nay (chi hien thi ban ghi hom nay tren trang chu)
  Future<void> loadAll({DateTime? date}) async {
    if (babyId.isEmpty) {
      emit(const TrackingLoaded());
      return;
    }
    emit(const TrackingLoading());
    try {
      final targetDate = date ?? DateTime.now();
      final today = DateTime.now();
      final results = await Future.wait([
        _repository.getFeedings(babyId),
        _repository.getSleepLogs(babyId),
        _repository.getSolidFoods(babyId),
        _repository.getWeights(babyId),
        _repository.getDailySummary(babyId, targetDate),
      ]);

      // Filter chi lay ban ghi cua ngay hom nay (Cach A — client-side)
      bool isToday(DateTime dt) {
        final localDt = dt.toLocal();
        return localDt.year == today.year && localDt.month == today.month && localDt.day == today.day;
      }

      final allFeedings = results[0] as dynamic;
      final allSleepLogs = results[1] as dynamic;
      final allSolidFoods = results[2] as dynamic;

      final todayFeedings = (allFeedings as List).where((f) => isToday(f.startTime)).toList();
      final todaySleepLogs = (allSleepLogs as List).where((s) => isToday(s.sleepStart)).toList();
      final todaySolidFoods = (allSolidFoods as List).where((sf) => isToday(sf.mealTime)).toList();

      emit(TrackingLoaded(
        feedings: todayFeedings as dynamic,
        sleepLogs: todaySleepLogs as dynamic,
        solidFoods: todaySolidFoods as dynamic,
        weights: results[3] as dynamic,
        dailySummary: results[4] as dynamic,
      ));
    } catch (e) {
      emit(TrackingError(message: e.toString().replaceAll('Exception: ', '')));
    }
  }

  // ── FEEDING ──────────────────────────────────────────────

  Future<void> addFeeding({
    required String feedingType,
    int? amountML,
    int? bottleSizeML,
    required DateTime startTime,
    DateTime? endTime,
    String? note,
  }) async {
    if (endTime == null) {
      final hasOngoingSleep = _currentData.sleepLogs.any((s) => s.sleepEnd == null);
      if (hasOngoingSleep) {
        emit(TrackingError(
          message: 'Bé đang ngủ. Vui lòng đánh dấu bé đã dậy trước khi cho bé bú.',
          current: _currentData,
        ));
        emit(_currentData);
        return;
      }
      final hasOngoingFeeding = _currentData.feedings.any((f) => f.endTime == null);
      if (hasOngoingFeeding) {
        emit(TrackingError(
          message: 'Bé đang có một cữ bú chưa kết thúc.',
          current: _currentData,
        ));
        emit(_currentData);
        return;
      }
    }
    emit(TrackingActionLoading(_currentData));
    try {
      final newLog = await _repository.createFeeding(
        babyId: babyId,
        feedingType: feedingType,
        amountML: amountML,
        bottleSizeML: bottleSizeML,
        startTime: startTime,
        endTime: endTime,
        note: note,
      );
      final updated = _currentData.copyWith(
        feedings: [newLog, ..._currentData.feedings],
      );
      emit(TrackingActionSuccess(
        message: 'Da ghi nhan lan bu thanh cong!',
        data: updated,
      ));
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  Future<void> deleteFeeding(String feedingId) async {
    emit(TrackingActionLoading(_currentData));
    try {
      await _repository.deleteFeeding(babyId, feedingId);
      final updated = _currentData.copyWith(
        feedings: _currentData.feedings
            .where((f) => f.id != feedingId)
            .toList(),
      );
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  Future<void> finishFeeding({
    required String feedingId,
    required DateTime endTime,
    int? amountML,
  }) async {
    emit(TrackingActionLoading(_currentData));
    try {
      final updatedLog = await _repository.updateFeeding(
        babyId: babyId,
        feedingId: feedingId,
        endTime: endTime,
        amountML: amountML,
      );
      // Thay the log cu bang log moi da cap nhat
      final updatedFeedings = _currentData.feedings
          .map((f) => f.id == feedingId ? updatedLog : f)
          .toList();
      
      // Load lai daily summary vi chi so sua da thay doi
      final newSummary = await _repository.getDailySummary(babyId, DateTime.now());
      
      final updated = _currentData.copyWith(
        feedings: updatedFeedings,
        dailySummary: newSummary,
      );
      
      emit(TrackingActionSuccess(
        message: 'Bé đã bú xong! Đã cập nhật cữ bú 🍼',
        data: updated,
      ));
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  // ── SLEEP ─────────────────────────────────────────────────

  Future<void> addSleep({
    required DateTime sleepStart,
    DateTime? sleepEnd,
    String? quality,
    String? note,
  }) async {
    if (sleepEnd == null) {
      final hasOngoingSleep = _currentData.sleepLogs.any((s) => s.sleepEnd == null);
      if (hasOngoingSleep) {
        emit(TrackingError(
          message: 'Bé đang có một giấc ngủ chưa kết thúc.',
          current: _currentData,
        ));
        emit(_currentData);
        return;
      }
      final hasOngoingFeeding = _currentData.feedings.any((f) => f.endTime == null);
      if (hasOngoingFeeding) {
        emit(TrackingError(
          message: 'Bé đang bú. Vui lòng kết thúc cữ bú trước khi cho bé ngủ.',
          current: _currentData,
        ));
        emit(_currentData);
        return;
      }
    }
    emit(TrackingActionLoading(_currentData));
    try {
      final newLog = await _repository.createSleep(
        babyId: babyId,
        sleepStart: sleepStart,
        sleepEnd: sleepEnd,
        quality: quality,
        note: note,
      );
      final updated = _currentData.copyWith(
        sleepLogs: [newLog, ..._currentData.sleepLogs],
      );
      emit(TrackingActionSuccess(
        message: 'Da ghi nhan giac ngu thanh cong!',
        data: updated,
      ));
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  Future<void> wakeUpSleep(String sleepId) async {
    emit(TrackingActionLoading(_currentData));
    try {
      final updated_log = await _repository.updateSleep(
        babyId: babyId,
        sleepId: sleepId,
        sleepEnd: DateTime.now(),
      );
      // Thay the log cu bang log moi da cap nhat
      final updated = _currentData.copyWith(
        sleepLogs: _currentData.sleepLogs
            .map((s) => s.id == sleepId ? updated_log : s)
            .toList(),
      );
      emit(TrackingActionSuccess(
        message: 'Bé đã dậy! Đã cập nhật giấc ngủ 🌞',
        data: updated,
      ));
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  Future<void> deleteSleep(String sleepId) async {
    emit(TrackingActionLoading(_currentData));
    try {
      await _repository.deleteSleep(babyId, sleepId);
      final updated = _currentData.copyWith(
        sleepLogs: _currentData.sleepLogs
            .where((s) => s.id != sleepId)
            .toList(),
      );
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }


  // ── SOLID FOOD ────────────────────────────────────────────

  Future<void> addSolidFood({
    required DateTime mealTime,
    String? foodName,
    String? foodType,
    int? amountGram,
    String? reaction,
    String? allergyNote,
    String? note,
  }) async {
    final hasOngoingSleep = _currentData.sleepLogs.any((s) => s.sleepEnd == null);
    if (hasOngoingSleep) {
      emit(TrackingError(
        message: 'Bé đang ngủ. Vui lòng đánh dấu bé đã dậy trước khi cho bé ăn dặm.',
        current: _currentData,
      ));
      emit(_currentData);
      return;
    }
    final hasOngoingFeeding = _currentData.feedings.any((f) => f.endTime == null);
    if (hasOngoingFeeding) {
      emit(TrackingError(
        message: 'Bé đang bú. Vui lòng kết thúc cữ bú trước khi cho bé ăn dặm.',
        current: _currentData,
      ));
      emit(_currentData);
      return;
    }
    emit(TrackingActionLoading(_currentData));
    try {
      final newLog = await _repository.createSolidFood(
        babyId: babyId,
        mealTime: mealTime,
        foodName: foodName,
        foodType: foodType,
        amountGram: amountGram,
        reaction: reaction,
        allergyNote: allergyNote,
        note: note,
      );
      final updated = _currentData.copyWith(
        solidFoods: [newLog, ..._currentData.solidFoods],
      );
      emit(TrackingActionSuccess(
        message: 'Da ghi nhan bua an dam thanh cong!',
        data: updated,
      ));
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  Future<void> deleteSolidFood(String solidFoodId) async {
    emit(TrackingActionLoading(_currentData));
    try {
      await _repository.deleteSolidFood(babyId, solidFoodId);
      final updated = _currentData.copyWith(
        solidFoods: _currentData.solidFoods
            .where((f) => f.id != solidFoodId)
            .toList(),
      );
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  // ── WEIGHT ────────────────────────────────────────────────

  Future<void> addWeight({
    double? weightKg,
    DateTime? measuredAt,
  }) async {
    emit(TrackingActionLoading(_currentData));
    try {
      final newLog = await _repository.createWeight(
        babyId: babyId,
        weightKg: weightKg,
        measuredAt: measuredAt ?? DateTime.now(),
      );
      final updated = _currentData.copyWith(
        weights: [newLog, ..._currentData.weights],
      );
      emit(TrackingActionSuccess(
        message: 'Da ghi nhan can nang thanh cong!',
        data: updated,
      ));
      emit(updated);
    } catch (e) {
      emit(TrackingError(
        message: e.toString().replaceAll('Exception: ', ''),
        current: _currentData,
      ));
      emit(_currentData);
    }
  }

  @override
  Future<void> close() {
    _eventSubscription?.cancel();
    return super.close();
  }
}
