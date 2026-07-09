import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/pregnancy_entity.dart';

class AppointmentTile extends StatelessWidget {
  final AppointmentEntity appointment;
  final VoidCallback? onComplete;

  const AppointmentTile({
    super.key,
    required this.appointment,
    this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final completed = appointment.isCompleted;
    final formattedDate =
        '${appointment.appointmentDate.day.toString().padLeft(2, '0')}/${appointment.appointmentDate.month.toString().padLeft(2, '0')}/${appointment.appointmentDate.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: completed ? AppColors.primaryPastel : AppColors.border,
          width: completed ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Week Circle Indicator
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: completed
                  ? AppColors.primaryPastel
                  : AppColors.background,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              'T${appointment.weekNumber}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: completed ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Appointment Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: completed
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    decoration:
                        completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formattedDate,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (appointment.description != null &&
                    appointment.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    appointment.description!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Completion Checkbox Button
          if (completed)
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.primary,
              size: 26,
            )
          else
            GestureDetector(
              onTap: onComplete,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.primary,
                    width: 2,
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(
                    color: Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
