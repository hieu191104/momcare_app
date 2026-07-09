import 'package:equatable/equatable.dart';
import '../../../../domain/entities/custom_appointment_entity.dart';

abstract class CustomAppointmentState extends Equatable {
  const CustomAppointmentState();

  @override
  List<Object?> get props => [];
}

class CustomAppointmentInitial extends CustomAppointmentState {
  const CustomAppointmentInitial();
}

class CustomAppointmentLoading extends CustomAppointmentState {
  const CustomAppointmentLoading();
}

class CustomAppointmentLoaded extends CustomAppointmentState {
  final List<CustomAppointmentEntity> appointments;

  const CustomAppointmentLoaded(this.appointments);

  @override
  List<Object?> get props => [appointments];
}

class CustomAppointmentError extends CustomAppointmentState {
  final String message;

  const CustomAppointmentError(this.message);

  @override
  List<Object?> get props => [message];
}

class CustomAppointmentActionSuccess extends CustomAppointmentState {
  final String message;

  const CustomAppointmentActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}
