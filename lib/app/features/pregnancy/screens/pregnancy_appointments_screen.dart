import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../cubit/pregnancy_cubit.dart';
import '../cubit/pregnancy_state.dart';
import '../widgets/appointment_tile.dart';

class PregnancyAppointmentsScreen extends StatelessWidget {
  final PregnancyCubit cubit;

  const PregnancyAppointmentsScreen({super.key, required this.cubit});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: cubit,
      child: const _PregnancyAppointmentsView(),
    );
  }
}

class _PregnancyAppointmentsView extends StatelessWidget {
  const _PregnancyAppointmentsView();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Lịch khám thai định kỳ',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          bottom: const TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [
              Tab(text: 'Sắp tới'),
              Tab(text: 'Đã hoàn thành'),
            ],
          ),
        ),
        body: BlocBuilder<PregnancyCubit, PregnancyState>(
          builder: (context, state) {
            if (state is! PregnancyLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            final upcoming =
                state.appointments.where((a) => !a.isCompleted).toList();
            final completed =
                state.appointments.where((a) => a.isCompleted).toList();

            return TabBarView(
              children: [
                _buildAppointmentsList(context, upcoming, 'Không có lịch khám sắp tới'),
                _buildAppointmentsList(context, completed, 'Chưa có lịch khám nào được hoàn thành'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAppointmentsList(
    BuildContext context,
    List<dynamic> list,
    String emptyText,
  ) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🌸', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                emptyText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final appt = list[index];
        return AppointmentTile(
          appointment: appt,
          onComplete: () {
            context.read<PregnancyCubit>().completeAppointment(appt.id);
          },
        );
      },
    );
  }
}
