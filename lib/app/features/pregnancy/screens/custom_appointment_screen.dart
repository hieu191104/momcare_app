import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/custom_appointment_entity.dart';
import '../cubit/custom_appointment_cubit.dart';
import '../cubit/custom_appointment_state.dart';
import '../widgets/create_appointment_dialog.dart';

class CustomAppointmentScreen extends StatefulWidget {
  const CustomAppointmentScreen({super.key});

  @override
  State<CustomAppointmentScreen> createState() => _CustomAppointmentScreenState();
}

class _CustomAppointmentScreenState extends State<CustomAppointmentScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomAppointmentCubit>().loadAppointments();
    });
  }

  void _showCreateDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const CreateAppointmentDialog(),
    );

    if (result != null && mounted) {
      context.read<CustomAppointmentCubit>().createAppointment(
            title: result['title'],
            category: result['category'],
            appointmentDate: result['appointmentDate'],
            location: result['location'],
            description: result['description'],
            isDaily: result['isDaily'] ?? false,
          );
    }
  }

  void _showEditDialog(CustomAppointmentEntity appointment) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => CreateAppointmentDialog(appointment: appointment),
    );

    if (result != null && mounted) {
      context.read<CustomAppointmentCubit>().updateAppointment(
            appointment.id,
            title: result['title'],
            category: result['category'],
            appointmentDate: result['appointmentDate'],
            location: result['location'],
            description: result['description'],
            isDaily: result['isDaily'] ?? false,
          );
    }
  }

  void _confirmDelete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa?'),
        content: const Text('Bạn có chắc chắn muốn xóa lịch hẹn này không? Hành động này không thể hoàn tác.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context.read<CustomAppointmentCubit>().deleteAppointment(id);
    }
  }

  void _completeAppointment(CustomAppointmentEntity appointment) async {
    final notesCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hoàn thành lịch hẹn ✅', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bạn đã tham gia lịch hẹn "${appointment.title}"? Hãy lưu lại kết quả hoặc ghi chú khám dưới đây:'),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Ví dụ: Bác sĩ bảo bé phát triển tốt, hẹn 2 tuần sau khám lại...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Hoàn thành', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      context.read<CustomAppointmentCubit>().completeAppointment(
            appointment.id,
            resultNotes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
          );
    }
  }

  String _getCategoryEmoji(String category) {
    switch (category) {
      case 'KHÁM_THAI':
        return '🤰';
      case 'KHÁM_MẸ':
        return '🌸';
      case 'TIÊM_CHỦNG':
        return '💉';
      default:
        return '📅';
    }
  }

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
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Lịch Hẹn Của Tôi',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          bottom: const TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [
              Tab(text: 'Lịch hằng ngày 🔁'),
              Tab(text: 'Lịch hẹn 📅'),
            ],
          ),
        ),
        body: BlocConsumer<CustomAppointmentCubit, CustomAppointmentState>(
          listener: (context, state) {
            if (state is CustomAppointmentActionSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            }
            if (state is CustomAppointmentError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is CustomAppointmentLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (state is CustomAppointmentLoaded) {
              final daily = state.appointments.where((a) => a.isDaily).toList();
              final nonDaily = state.appointments.where((a) => !a.isDaily).toList();

              return TabBarView(
                children: [
                  _buildDailyList(daily),
                  _buildNonDailyList(nonDaily),
                ],
              );
            }

            return Center(
              child: ElevatedButton(
                onPressed: () => context.read<CustomAppointmentCubit>().loadAppointments(),
                child: const Text('Tải lại lịch hẹn'),
              ),
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCreateDialog,
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text('Thêm lịch hẹn', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildDailyList(List<CustomAppointmentEntity> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔁', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text(
              'Bạn không có lịch nhắc nhở hằng ngày nào',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final appt = list[index];
        return _buildAppointmentCard(appt, showCompleteButton: false);
      },
    );
  }

  Widget _buildNonDailyList(List<CustomAppointmentEntity> list) {
    final upcoming = list.where((a) => !a.isCompleted).toList();
    final completed = list.where((a) => a.isCompleted).toList();

    if (upcoming.isEmpty && completed.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📅', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text(
              'Chưa có lịch hẹn nào được tạo',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    List<Widget> items = [];
    if (upcoming.isNotEmpty) {
      items.add(const Padding(
        padding: EdgeInsets.only(bottom: 12, top: 4),
        child: Text('⏰ Sắp tới', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
      ));
      items.addAll(upcoming.map((appt) => _buildAppointmentCard(appt, showCompleteButton: true)));
    }

    if (completed.isNotEmpty) {
      if (upcoming.isNotEmpty) {
        items.add(const SizedBox(height: 16));
      }
      items.add(const Padding(
        padding: EdgeInsets.only(bottom: 12, top: 4),
        child: Text('✅ Đã hoàn thành', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textSecondary)),
      ));
      items.addAll(completed.map((appt) => _buildAppointmentCard(appt, showCompleteButton: false)));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
      children: items,
    );
  }

  Widget _buildAppointmentCard(CustomAppointmentEntity appt, {required bool showCompleteButton}) {
    final formattedDate = DateFormat('HH:mm - dd/MM/yyyy').format(appt.appointmentDate.toLocal());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appt.isCompleted ? AppColors.primaryPastel : AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: appt.isCompleted ? AppColors.primaryPastel : Colors.grey.shade100,
          child: Text(_getCategoryEmoji(appt.category), style: const TextStyle(fontSize: 20)),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                appt.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: appt.isCompleted ? AppColors.textSecondary : AppColors.textPrimary,
                  decoration: appt.isCompleted ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (appt.isDaily)
              Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryPastel.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Hằng ngày',
                  style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time_rounded, size: 14, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text(
                  formattedDate,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            if (appt.location != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      appt.location!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ]
          ],
        ),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (appt.description != null && appt.description!.isNotEmpty) ...[
            const Text('Ghi chú của bạn:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(appt.description!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 12),
          ],
          if (appt.resultNotes != null && appt.resultNotes!.isNotEmpty) ...[
            const Text('Kết quả buổi khám:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary)),
            const SizedBox(height: 4),
            Text(appt.resultNotes!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
            const SizedBox(height: 12),
          ],
          
          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!appt.isCompleted) ...[
                OutlinedButton.icon(
                  onPressed: () => _showEditDialog(appt),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Sửa'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
                if (showCompleteButton) ...[
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _completeAppointment(appt),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Hoàn thành'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ],
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                onPressed: () => _confirmDelete(appt.id),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}
