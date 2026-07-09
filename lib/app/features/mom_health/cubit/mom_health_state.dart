
import 'package:momcareapp/data/models/mom_health_models.dart';

abstract class MomHealthState {
  const MomHealthState();
}

class MomHealthInitial extends MomHealthState {
  const MomHealthInitial();
}

class MomHealthLoading extends MomHealthState {
  const MomHealthLoading();
}

class MomHealthLoaded extends MomHealthState {
  final MomHealthSummaryModel summary;
  final List<MomHealthLogModel> logs;
  final MentalHealthAnalysisModel mentalAnalysis;
  final List<MentalHealthLogModel> mentalHistory;
  
  // Submission status flags
  final bool isSubmittingLog;
  final bool isSubmittingMood;
  final bool isSubmittingEpds;
  
  final String? successMessage;
  final String? errorMessage;

  const MomHealthLoaded({
    required this.summary,
    required this.logs,
    required this.mentalAnalysis,
    required this.mentalHistory,
    this.isSubmittingLog = false,
    this.isSubmittingMood = false,
    this.isSubmittingEpds = false,
    this.successMessage,
    this.errorMessage,
  });

  MomHealthLoaded copyWith({
    MomHealthSummaryModel? summary,
    List<MomHealthLogModel>? logs,
    MentalHealthAnalysisModel? mentalAnalysis,
    List<MentalHealthLogModel>? mentalHistory,
    bool? isSubmittingLog,
    bool? isSubmittingMood,
    bool? isSubmittingEpds,
    String? successMessage,
    String? errorMessage,
  }) {
    return MomHealthLoaded(
      summary: summary ?? this.summary,
      logs: logs ?? this.logs,
      mentalAnalysis: mentalAnalysis ?? this.mentalAnalysis,
      mentalHistory: mentalHistory ?? this.mentalHistory,
      isSubmittingLog: isSubmittingLog ?? this.isSubmittingLog,
      isSubmittingMood: isSubmittingMood ?? this.isSubmittingMood,
      isSubmittingEpds: isSubmittingEpds ?? this.isSubmittingEpds,
      successMessage: successMessage,
      errorMessage: errorMessage,
    );
  }
}

class MomHealthError extends MomHealthState {
  final String message;
  const MomHealthError(this.message);
}
