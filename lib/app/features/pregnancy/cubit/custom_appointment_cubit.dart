import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/app_event_bus.dart';
import '../../../../data/repositories/custom_appointment_repository.dart';
import 'custom_appointment_state.dart';

class CustomAppointmentCubit extends Cubit<CustomAppointmentState> {
  final CustomAppointmentRepository _repository;
  StreamSubscription? _eventSubscription;

  CustomAppointmentCubit(this._repository) : super(const CustomAppointmentInitial()) {
    _eventSubscription = AppEventBus().onEvent.listen((event) {
      if (event is AppointmentUpdatedEvent) {
        loadAppointments();
      }
    });
  }

  Future<void> loadAppointments() async {
    emit(const CustomAppointmentLoading());
    try {
      final list = await _repository.getCustomAppointments();
      emit(CustomAppointmentLoaded(list));
    } catch (e) {
      emit(CustomAppointmentError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> createAppointment({
    required String title,
    String? description,
    required DateTime appointmentDate,
    String? location,
    required String category,
    bool isDaily = false,
  }) async {
    final currentState = state;
    List<dynamic> currentList = [];
    if (currentState is CustomAppointmentLoaded) {
      currentList = currentState.appointments;
    }

    emit(const CustomAppointmentLoading());
    try {
      await _repository.createCustomAppointment(
        title: title,
        description: description,
        appointmentDate: appointmentDate,
        location: location,
        category: category,
        isDaily: isDaily,
      );
      emit(const CustomAppointmentActionSuccess('Đã thêm lịch hẹn mới thành công! 🎉'));
      await loadAppointments();
    } catch (e) {
      emit(CustomAppointmentError(e.toString().replaceAll('Exception: ', '')));
      if (currentList.isNotEmpty) {
        emit(CustomAppointmentLoaded(List.from(currentList)));
      }
    }
  }

  Future<void> updateAppointment(
    String id, {
    required String title,
    String? description,
    required DateTime appointmentDate,
    String? location,
    required String category,
    bool isDaily = false,
  }) async {
    final currentState = state;
    List<dynamic> currentList = [];
    if (currentState is CustomAppointmentLoaded) {
      currentList = currentState.appointments;
    }

    emit(const CustomAppointmentLoading());
    try {
      await _repository.updateCustomAppointment(
        id,
        title: title,
        description: description,
        appointmentDate: appointmentDate,
        location: location,
        category: category,
        isDaily: isDaily,
      );
      emit(const CustomAppointmentActionSuccess('Cập nhật thông tin lịch hẹn thành công!'));
      await loadAppointments();
    } catch (e) {
      emit(CustomAppointmentError(e.toString().replaceAll('Exception: ', '')));
      if (currentList.isNotEmpty) {
        emit(CustomAppointmentLoaded(List.from(currentList)));
      }
    }
  }

  Future<void> completeAppointment(String id, {String? resultNotes}) async {
    final currentState = state;
    List<dynamic> currentList = [];
    if (currentState is CustomAppointmentLoaded) {
      currentList = currentState.appointments;
    }

    emit(const CustomAppointmentLoading());
    try {
      await _repository.completeCustomAppointment(id, resultNotes: resultNotes);
      emit(const CustomAppointmentActionSuccess('Lịch hẹn đã được đánh dấu hoàn thành! ✅'));
      await loadAppointments();
    } catch (e) {
      emit(CustomAppointmentError(e.toString().replaceAll('Exception: ', '')));
      if (currentList.isNotEmpty) {
        emit(CustomAppointmentLoaded(List.from(currentList)));
      }
    }
  }

  Future<void> deleteAppointment(String id) async {
    final currentState = state;
    List<dynamic> currentList = [];
    if (currentState is CustomAppointmentLoaded) {
      currentList = currentState.appointments;
    }

    emit(const CustomAppointmentLoading());
    try {
      await _repository.deleteCustomAppointment(id);
      emit(const CustomAppointmentActionSuccess('Đã xóa lịch hẹn thành công.'));
      await loadAppointments();
    } catch (e) {
      emit(CustomAppointmentError(e.toString().replaceAll('Exception: ', '')));
      if (currentList.isNotEmpty) {
        emit(CustomAppointmentLoaded(List.from(currentList)));
      }
    }
  }

  @override
  Future<void> close() {
    _eventSubscription?.cancel();
    return super.close();
  }
}
