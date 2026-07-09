import 'package:flutter/material.dart';
import '../../../../data/models/mom_health_models.dart';

class HealthWarningCard extends StatelessWidget {
  final HealthWarningMessageModel warning;

  const HealthWarningCard({
    Key? key,
    required this.warning,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final severity = warning.severity.toLowerCase();
    
    Color baseColor;
    Color bgColor;
    IconData icon;

    if (severity == 'high' || severity == 'danger' || severity == 'do') {
      baseColor = const Color(0xFFEF5350); // Coral Red
      bgColor = const Color(0xFFFFEBEE);
      icon = Icons.warning_rounded;
    } else if (severity == 'medium' || severity == 'warning' || severity == 'cam') {
      baseColor = const Color(0xFFFFB74D); // Warm Orange
      bgColor = const Color(0xFFFFF3E0);
      icon = Icons.error_outline_rounded;
    } else {
      baseColor = const Color(0xFF4DB6AC); // Teal Green
      bgColor = const Color(0xFFE0F2F1);
      icon = Icons.info_outline_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: baseColor.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: baseColor.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: baseColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: baseColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  warning.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: baseColor.withOpacity(0.95) == Colors.red ? Colors.red.shade800 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  warning.description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, size: 16, color: baseColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          warning.advice,
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
