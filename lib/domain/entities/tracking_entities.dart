import 'package:equatable/equatable.dart';

/// Domain Entity cho tracking log - Su bú sữa
class FeedingLogEntity extends Equatable {
  final String id;
  final String feedingType; // Breast | Bottle | Formula
  final int? amountML;
  final DateTime startTime;
  final DateTime? endTime;
  final String? note;

  const FeedingLogEntity({
    required this.id,
    required this.feedingType,
    this.amountML,
    required this.startTime,
    this.endTime,
    this.note,
  });

  /// Thoi luong bu (phut)
  int? get durationMinutes {
    if (endTime == null) return null;
    return endTime!.difference(startTime).inMinutes;
  }

  @override
  List<Object?> get props => [id, feedingType, amountML, startTime, endTime, note];
}

/// Domain Entity - Giac ngu cua be
class SleepLogEntity extends Equatable {
  final String id;
  final String babyId;
  final DateTime sleepStart;
  final DateTime? sleepEnd;
  final String? quality; // Good | Fair | Poor
  final String? note;
  final DateTime? createdAt;

  const SleepLogEntity({
    required this.id,
    required this.babyId,
    required this.sleepStart,
    this.sleepEnd,
    this.quality,
    this.note,
    this.createdAt,
  });

  /// Thoi luong ngu (phut)
  int? get durationMinutes {
    if (sleepEnd == null) return null;
    return sleepEnd!.difference(sleepStart).inMinutes;
  }

  /// Dang ngu (chua ket thuc)
  bool get isOngoing => sleepEnd == null;

  @override
  List<Object?> get props => [id, babyId, sleepStart, sleepEnd, quality, note];
}

/// Domain Entity - An dam cua be
class SolidFoodLogEntity extends Equatable {
  final String id;
  final String babyId;
  final DateTime mealTime;
  final String? foodName;
  final String? foodType;
  final int? amountGram;
  final String? reaction;
  final String? allergyNote;
  final String? note;
  final DateTime? createdAt;

  const SolidFoodLogEntity({
    required this.id,
    required this.babyId,
    required this.mealTime,
    this.foodName,
    this.foodType,
    this.amountGram,
    this.reaction,
    this.allergyNote,
    this.note,
    this.createdAt,
  });

  @override
  List<Object?> get props => [id, babyId, mealTime, foodName, foodType];
}

/// Domain Entity - Can nang cua be
class WeightLogEntity extends Equatable {
  final String id;
  final String babyId;
  final double? weightKg;
  final DateTime? measuredAt;
  final DateTime? createdAt;

  const WeightLogEntity({
    required this.id,
    required this.babyId,
    this.weightKg,
    this.measuredAt,
    this.createdAt,
  });

  @override
  List<Object?> get props => [id, babyId, weightKg, measuredAt];
}
