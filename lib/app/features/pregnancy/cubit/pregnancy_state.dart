import '../../../../domain/entities/pregnancy_entity.dart';

abstract class PregnancyState {}

class PregnancyInitial extends PregnancyState {}

class PregnancyLoading extends PregnancyState {}

class PregnancyLoaded extends PregnancyState {
  final PregnancyStatusEntity status;
  final List<AppointmentEntity> appointments;

  PregnancyLoaded({
    required this.status,
    required this.appointments,
  });

  PregnancyLoaded copyWith({
    PregnancyStatusEntity? status,
    List<AppointmentEntity>? appointments,
  }) {
    return PregnancyLoaded(
      status: status ?? this.status,
      appointments: appointments ?? this.appointments,
    );
  }
}

class PregnancyError extends PregnancyState {
  final String message;

  PregnancyError(this.message);
}
