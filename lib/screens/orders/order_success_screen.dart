import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/order.dart';
import '../../state/app_state.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/tax_invoice_sheet.dart';
import 'order_tracking_screen.dart';

class OrderSuccessScreen extends StatelessWidget {
  final OrderModel order;

  const OrderSuccessScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final liveOrder = store.orders.where((o) => o.id == order.id).firstOrNull ?? order;
    final addr = liveOrder.shippingAddress;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Order Confirmed', 'ការកុម្ម៉ង់ជោគជ័យ')),
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 760,
        child: ListView(
          padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.successLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 40),
                ),
                const SizedBox(height: 12),
                Text(
                  AppI18n.t(lang, 'Thank you for your order!', 'សូមអរគុណសម្រាប់ការកុម្ម៉ង់!'),
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  AppI18n.t(
                    lang,
                    'Your Bakong KHQR payment is confirmed and items are being prepared.',
                    'ការទូទាត់ Bakong KHQR ត្រូវបានបញ្ជាក់ ហើយកញ្ចប់ទំនិញកំពុងត្រូវបានរៀបចំ។',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.slate600),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${liveOrder.id} · ${liveOrder.paymentMethod}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderTrackingScreen(
                                initialOrder: liveOrder,
                                initialOrderId: liveOrder.id,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.local_shipping_outlined, size: 17),
                        label: Text(AppI18n.t(lang, 'Track Order', 'តាមដាន')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => TaxInvoiceSheet.show(context, liveOrder, lang),
                        icon: const Icon(Icons.receipt_long_outlined, size: 17),
                        label: Text(AppI18n.t(lang, 'Invoice', 'វិក្កយបត្រ')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppI18n.t(lang, 'Order Summary', 'សង្ខេបការកុម្ម៉ង់'),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
                const SizedBox(height: 10),
                Text(
                  '${addr.fullName} · ${addr.phone}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Text(
                  '${addr.address}, ${addr.city}, ${addr.province}',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.slate600),
                ),
                const SizedBox(height: 6),
                Text(
                  '${liveOrder.tracking.courier} · ${liveOrder.tracking.estimatedDelivery}',
                  style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
                const Divider(height: 22),
                ...liveOrder.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SmartImage(source: item.image),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              Text(
                                'Qty: ${item.quantity}${item.variant != null ? ' · ${item.variant}' : ''}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.slate500),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppFormatters.formatUsd(item.lineTotal),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(AppI18n.t(lang, 'Total Paid', 'សរុបបានទូទាត់'),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.formatUsd(order.total),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AppColors.primary),
                        ),
                        Text(
                          AppFormatters.formatKhr(order.total),
                          style: const TextStyle(fontSize: 11.5, color: AppColors.slate500),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: Text(AppI18n.t(lang, 'Continue Shopping', 'បន្តទិញទំនិញ')),
          ),
        ],
        ),
      ),
    );
  }
}
