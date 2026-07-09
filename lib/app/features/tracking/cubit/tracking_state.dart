import 'package:equatable/equatable.dart';
import '../../../../domain/entities/tracking_entities.dart';

// ── States ────────────────────────────────────────────────────────────────────

abstract class TrackingState extends Equatable {
  const TrackingState();
  @override
  List<Object?> get props => [];
}

class TrackingInitial extends TrackingState {
  const TrackingInitial();
}

class TrackingLoading extends TrackingState {
  const TrackingLoading();
}

/// Du lieu da load xong
class TrackingLoaded extends TrackingState {
  final List<FeedingLogEntity> feedings;
  final List<SleepLogEntity> sleepLogs;
  final List<SolidFoodLogEntity> solidFoods;
  final List<WeightLogEntity> weights;
  final Map<String, dynamic>? dailySummary;

  const TrackingLoaded({
    this.feedings = const [],
    this.sleepLogs = const [],
    this.solidFoods = const [],
    this.weights = const [],
    this.dailySummary,
  });

  TrackingLoaded copyWith({
    List<FeedingLogEntity>? feedings,
    List<SleepLogEntity>? sleepLogs,
    List<SolidFoodLogEntity>? solidFoods,
    List<WeightLogEntity>? weights,
    Map<String, dynamic>? dailySummary,
  }) =>
      TrackingLoaded(
        feedings: feedings ?? this.feedings,
        sleepLogs: sleepLogs ?? this.sleepLogs,
        solidFoods: solidFoods ?? this.solidFoods,
        weights: weights ?? this.weights,
        dailySummary: dailySummary ?? this.dailySummary,
      );

  @override
  List<Object?> get props =>
      [feedings, sleepLogs, solidFoods, weights, dailySummary];
}

/// Dang xu ly action (create/delete) — hien loading overlay
class TrackingActionLoading extends TrackingState {
  final TrackingLoaded current;
  const TrackingActionLoading(this.current);
  @override
  List<Object?> get props => [current];
}

class TrackingError extends TrackingState {
  final String message;
  final TrackingLoaded? current; // Giu lai du lieu cu neu co loi
  const TrackingError({required this.message, this.current});
  @override
  List<Object?> get props => [message];
}

class TrackingActionSuccess extends TrackingState {
  final String message;
  final TrackingLoaded data;
  const TrackingActionSuccess({required this.message, required this.data});
  @override
  List<Object?> get props => [message, data];
}
