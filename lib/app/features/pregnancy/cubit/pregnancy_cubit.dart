import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/repositories/pregnancy_repository_impl.dart';
import '../../../../domain/entities/pregnancy_entity.dart';
import 'pregnancy_state.dart';

class PregnancyCubit extends Cubit<PregnancyState> {
  final PregnancyRepositoryImpl _repository;

  PregnancyCubit(this._repository) : super(PregnancyInitial());

  Future<void> loadPregnancyData() async {
    emit(PregnancyLoading());
    try {
      final status = await _repository.getPregnancyStatus();
      final appointments = await _repository.getAppointments();
      emit(PregnancyLoaded(status: status, appointments: appointments));
    } catch (e) {
      emit(PregnancyError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> completeAppointment(String appointmentId) async {
    final currentState = state;
    if (currentState is PregnancyLoaded) {
      try {
        await _repository.completeAppointment(appointmentId);
        
        final updatedList = currentState.appointments.map((appt) {
          if (appt.id == appointmentId) {
            return AppointmentEntity(
              id: appt.id,
              pregnancyProfileId: appt.pregnancyProfileId,
              title: appt.title,
              description: appt.description,
              weekNumber: appt.weekNumber,
              appointmentDate: appt.appointmentDate,
              isCompleted: true,
              isNotified: appt.isNotified,
            );
          }
          return appt;
        }).toList();
        
        emit(currentState.copyWith(appointments: updatedList));
      } catch (e) {
        emit(PregnancyError(e.toString().replaceAll('Exception: ', '')));
      }
    }
  }
}
