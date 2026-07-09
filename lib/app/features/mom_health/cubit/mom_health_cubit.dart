import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:momcareapp/core/storage/token_storage.dart';
import 'package:momcareapp/data/models/mom_health_models.dart';
import 'package:momcareapp/data/repositories/mental_health_repository_impl.dart';
import 'package:momcareapp/data/repositories/mom_health_repository_impl.dart';
import 'mom_health_state.dart';

class MomHealthCubit extends Cubit<MomHealthState> {
  final MomHealthRepositoryImpl _momHealthRepo;
  final MentalHealthRepositoryImpl _mentalHealthRepo;
  final TokenStorage _tokenStorage;

  MomHealthCubit({
    required MomHealthRepositoryImpl momHealthRepo,
    required MentalHealthRepositoryImpl mentalHealthRepo,
    required TokenStorage tokenStorage,
  })  : _momHealthRepo = momHealthRepo,
        _mentalHealthRepo = mentalHealthRepo,
        _tokenStorage = tokenStorage,
        super(const MomHealthInitial());

  String _getMotherId() {
    final uid = _tokenStorage.userId;
    if (uid == null || uid.isEmpty) {
      throw Exception('Không tìm thấy ID người dùng. Vui lòng đăng nhập lại.');
    }
    return uid;
  }

  Future<void> fetchMomHealthData() async {
    emit(const MomHealthLoading());
    try {
      final motherId = _getMotherId();
      
      final summary = await _momHealthRepo.getSummary(motherId);
      final logs = await _momHealthRepo.getLogs(motherId);
      final mentalAnalysis = await _mentalHealthRepo.getLatestMentalHealthAnalysis();
      final mentalHistory = await _mentalHealthRepo.getMentalHealthHistory(days: 30);

      emit(MomHealthLoaded(
        summary: summary,
        logs: logs,
        mentalAnalysis: mentalAnalysis,
        mentalHistory: mentalHistory,
      ));
    } catch (e) {
      emit(MomHealthError(e.toString()));
    }
  }

  Future<void> addMomHealthLog(MomHealthLogModel log) async {
    final currentState = state;
    if (currentState is! MomHealthLoaded) return;

    emit(currentState.copyWith(isSubmittingLog: true, successMessage: null, errorMessage: null));
    try {
      final motherId = _getMotherId();
      await _momHealthRepo.createLog(motherId: motherId, log: log);
      
      // Refresh all data
      final summary = await _momHealthRepo.getSummary(motherId);
      final logs = await _momHealthRepo.getLogs(motherId);
      final mentalAnalysis = await _mentalHealthRepo.getLatestMentalHealthAnalysis();

      emit(currentState.copyWith(
        summary: summary,
        logs: logs,
        mentalAnalysis: mentalAnalysis,
        isSubmittingLog: false,
        successMessage: 'Ghi nhận sức khỏe thành công!',
      ));
    } catch (e) {
      emit(currentState.copyWith(
        isSubmittingLog: false,
        errorMessage: 'Ghi nhận thất bại: $e',
      ));
    }
  }

  Future<void> deleteMomHealthLog(String logId) async {
    final currentState = state;
    if (currentState is! MomHealthLoaded) return;

    try {
      final motherId = _getMotherId();
      await _momHealthRepo.deleteLog(id: logId, motherId: motherId);

      // Refresh data
      final summary = await _momHealthRepo.getSummary(motherId);
      final logs = await _momHealthRepo.getLogs(motherId);

      emit(currentState.copyWith(
        summary: summary,
        logs: logs,
        successMessage: 'Đã xóa nhật ký sức khỏe.',
      ));
    } catch (e) {
      emit(currentState.copyWith(
        errorMessage: 'Xóa nhật ký thất bại: $e',
      ));
    }
  }

  Future<void> addMoodCheckIn({
    required String mood,
    String? notes,
  }) async {
    final currentState = state;
    if (currentState is! MomHealthLoaded) return;

    emit(currentState.copyWith(isSubmittingMood: true, successMessage: null, errorMessage: null));
    try {
      final motherId = _getMotherId();
      final newLog = MentalHealthLogModel(
        id: '',
        motherId: motherId,
        mood: mood,
        notes: notes,
        loggedAt: DateTime.now(),
        createdAt: DateTime.now(),
      );

      await _mentalHealthRepo.createMentalHealthLog(newLog);

      // Refresh mental health
      final mentalAnalysis = await _mentalHealthRepo.getLatestMentalHealthAnalysis();
      final mentalHistory = await _mentalHealthRepo.getMentalHealthHistory(days: 30);
      final summary = await _momHealthRepo.getSummary(motherId);

      emit(currentState.copyWith(
        mentalAnalysis: mentalAnalysis,
        mentalHistory: mentalHistory,
        summary: summary,
        isSubmittingMood: false,
        successMessage: 'Ghi nhận tâm trạng thành công!',
      ));
    } catch (e) {
      emit(currentState.copyWith(
        isSubmittingMood: false,
        errorMessage: 'Ghi nhận tâm trạng thất bại: $e',
      ));
    }
  }

  Future<void> submitEpdsTest({
    required List<int> answers,
    String? notes,
  }) async {
    final currentState = state;
    if (currentState is! MomHealthLoaded) return;

    emit(currentState.copyWith(isSubmittingEpds: true, successMessage: null, errorMessage: null));
    try {
      final motherId = _getMotherId();
      final totalScore = answers.reduce((value, element) => value + element);

      final newLog = MentalHealthLogModel(
        id: '',
        motherId: motherId,
        mood: 'EPDS Test (Điểm: $totalScore)',
        notes: notes,
        epdsScore: totalScore,
        epdsAnswersJson: jsonEncode(answers),
        loggedAt: DateTime.now(),
        createdAt: DateTime.now(),
      );

      await _mentalHealthRepo.createMentalHealthLog(newLog);

      // Refresh mental health
      final mentalAnalysis = await _mentalHealthRepo.getLatestMentalHealthAnalysis();
      final mentalHistory = await _mentalHealthRepo.getMentalHealthHistory(days: 30);
      final summary = await _momHealthRepo.getSummary(motherId);

      emit(currentState.copyWith(
        mentalAnalysis: mentalAnalysis,
        mentalHistory: mentalHistory,
        summary: summary,
        isSubmittingEpds: false,
        successMessage: 'Hoàn thành bài kiểm tra EPDS!',
      ));
    } catch (e) {
      emit(currentState.copyWith(
        isSubmittingEpds: false,
        errorMessage: 'Gửi kết quả EPDS thất bại: $e',
      ));
    }
  }

  void clearAlerts() {
    final currentState = state;
    if (currentState is MomHealthLoaded) {
      emit(currentState.copyWith(successMessage: null, errorMessage: null));
    }
  }
}
