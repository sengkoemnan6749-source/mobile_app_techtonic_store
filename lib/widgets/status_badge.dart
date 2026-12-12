import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/i18n.dart';

class OrderStatusBadge extends StatelessWidget {
  final String status;
  final String language;

  const OrderStatusBadge({
    super.key,
    required this.status,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final label = AppI18n.translateOrderStatus(status, language);
    final lower = AppI18n.formatOrderStatus(status).toLowerCase();

    Color dotColor = AppColors.warning;
    Color textColor = const Color(0xFFB45309);
    Color bgColor = AppColors.warningLight;

    if (lower.contains('deliver') && !lower.contains('out')) {
      dotColor = AppColors.success;
      textColor = const Color(0xFF047857);
      bgColor = AppColors.successLight;
    } else if (lower.contains('out') || lower.contains('ship') || lower.contains('transit')) {
      dotColor = AppColors.primary;
      textColor = AppColors.primaryDark;
      bgColor = AppColors.primarySoft;
    } else if (lower.contains('cancel')) {
      dotColor = AppColors.danger;
      textColor = const Color(0xFFBE123C);
      bgColor = AppColors.dangerLight;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
