import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/i18n.dart';

class OrderStepper extends StatelessWidget {
  final String currentStatus;
  final String language;

  const OrderStepper({
    super.key,
    required this.currentStatus,
    required this.language,
  });

  int _resolveStepIndex() {
    final s = currentStatus.trim().toLowerCase();
    if (s.contains('cancel')) return -1;
    if (s.contains('deliver') && !s.contains('out')) return 4;
    if (s.contains('out')) return 3;
    if (s.contains('ship')) return 2;
    if (s.contains('process') || s.contains('pack')) return 1;
    return 0; // Confirmed / Pending
  }

  @override
  Widget build(BuildContext context) {
    final activeIdx = _resolveStepIndex();
    if (activeIdx == -1) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.dangerLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: AppColors.danger),
            const SizedBox(width: 10),
            Text(
              AppI18n.t(language, 'Order Cancelled', 'ការកុម្ម៉ង់ត្រូវបានបោះបង់'),
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    final stages = [
      (icon: Icons.check_circle_outline_rounded, label: AppI18n.t(language, 'Confirmed', 'បានបញ្ជាក់')),
      (icon: Icons.inventory_2_outlined, label: AppI18n.t(language, 'Processing', 'កំពុងរៀបចំ')),
      (icon: Icons.local_shipping_outlined, label: AppI18n.t(language, 'Shipped', 'បានដឹកចេញ')),
      (icon: Icons.delivery_dining_outlined, label: AppI18n.t(language, 'Out for Delivery', 'កំពុងដឹកជញ្ជូន')),
      (icon: Icons.home_outlined, label: AppI18n.t(language, 'Delivered', 'បានប្រគល់')),
    ];

    return Column(
      children: stages.asMap().entries.map((entry) {
        final idx = entry.key;
        final stage = entry.value;
        final done = idx <= activeIdx;
        final isCurrent = idx == activeIdx;
        final isLast = idx == stages.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: done ? AppColors.primary : AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCurrent ? AppColors.primarySoft : Colors.transparent,
                      width: isCurrent ? 3 : 0,
                    ),
                  ),
                  child: Icon(
                    stage.icon,
                    size: 16,
                    color: done ? Colors.white : AppColors.slate400,
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2.5,
                    height: 24,
                    color: idx < activeIdx ? AppColors.primary : AppColors.border,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  stage.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w700,
                    color: done ? AppColors.slate900 : AppColors.slate400,
                  ),
                ),
              ),
            ),
            if (isCurrent)
              Container(
                margin: const EdgeInsets.only(top: 3),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  AppI18n.t(language, 'Current', 'បច្ចុប្បន្ន'),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
          ],
        );
      }).toList(),
    );
  }
}
