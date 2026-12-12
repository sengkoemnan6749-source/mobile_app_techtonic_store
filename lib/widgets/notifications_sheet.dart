import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/i18n.dart';
import '../models/order.dart';
import '../models/promo.dart';
import '../screens/orders/order_tracking_screen.dart';
import '../state/app_state.dart';
import 'status_badge.dart';

class NotificationsSheet extends StatefulWidget {
  const NotificationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const NotificationsSheet(),
    );
  }

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  bool _refreshing = false;

  Future<void> _refreshAll(StoreState store) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await Future.wait([
        store.refreshOrders(),
        store.refreshCatalog(),
      ]);
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  void _openTracking(BuildContext context, {OrderModel? order}) {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(initialOrder: order),
      ),
    );
  }

  Future<void> _copyPromoCode(
    BuildContext context,
    String lang,
    PromoCodeModel promo,
  ) async {
    await Clipboard.setData(ClipboardData(text: promo.code));
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          AppI18n.t(
            lang,
            'Promo code ${promo.code} copied',
            'បានចម្លងកូដប្រូម៉ូសិន ${promo.code}',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final orders = store.orders.take(5).toList();
    final promos = store.activePromos;
    final totalCount = store.orders.length + promos.length;
    final maxHeight = MediaQuery.of(context).size.height * 0.84;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x260F172A),
              blurRadius: 28,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            AppI18n.t(lang, 'Notifications', 'ការជូនដំណឹង'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slate900,
                            ),
                          ),
                        ),
                        if (totalCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$totalCount',
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: AppI18n.t(lang, 'Refresh', 'ធ្វើបច្ចុប្បន្នភាព'),
                    onPressed: _refreshing ? null : () => _refreshAll(store),
                    icon: _refreshing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            color: AppColors.slate700,
                            size: 21,
                          ),
                  ),
                  IconButton(
                    tooltip: AppI18n.t(lang, 'Close', 'បិទ'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.slate700,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.borderLight),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                children: [
                  if (orders.isEmpty && promos.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.slate500,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppI18n.t(
                              lang,
                              'No notifications yet',
                              'មិនទាន់មានការជូនដំណឹងនៅឡើយទេ',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slate900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppI18n.t(
                              lang,
                              'Order status updates and active promo deals will appear here.',
                              'ការអាប់ដេតស្ថានភាពការកុម្ម៉ង់ និងប្រូម៉ូសិនសកម្មនឹងបង្ហាញនៅទីនេះ។',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.slate600,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (orders.isNotEmpty) ...[
                    _SectionHeader(
                      title: AppI18n.t(
                        lang,
                        'Order Updates',
                        'ការអាប់ដេតការកុម្ម៉ង់',
                      ),
                      count: store.orders.length,
                    ),
                    const SizedBox(height: 8),
                    ...orders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _OrderNotificationCard(
                          order: order,
                          lang: lang,
                          onTap: () => _openTracking(context, order: order),
                        ),
                      ),
                    ),
                    if (promos.isNotEmpty) const SizedBox(height: 6),
                  ],
                  if (promos.isNotEmpty) ...[
                    _SectionHeader(
                      title: AppI18n.t(
                        lang,
                        'Active Promos & Deals',
                        'ប្រូម៉ូសិន និងការបញ្ចុះតម្លៃ',
                      ),
                      count: promos.length,
                    ),
                    const SizedBox(height: 8),
                    ...promos.map(
                      (promo) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PromoNotificationCard(
                          promo: promo,
                          lang: lang,
                          onCopy: () => _copyPromoCode(context, lang, promo),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.borderLight)),
              ),
              child: OutlinedButton.icon(
                onPressed: () => _openTracking(context),
                icon: const Icon(Icons.local_shipping_outlined, size: 19),
                label: Text(
                  AppI18n.t(
                    lang,
                    'Lookup Order by ID',
                    'ស្វែងរកការកុម្ម៉ង់តាមលេខសម្គាល់',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primarySoft, width: 1.4),
                  backgroundColor: AppColors.primarySoft.withValues(alpha: 0.45),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              color: AppColors.slate700,
            ),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.slate500,
          ),
        ),
      ],
    );
  }
}

class _OrderNotificationCard extends StatelessWidget {
  final OrderModel order;
  final String lang;
  final VoidCallback onTap;

  const _OrderNotificationCard({
    required this.order,
    required this.lang,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final events = order.tracking.events;
    final latestEvent = events.isNotEmpty ? events.last : null;
    final subtitle = (latestEvent?.note.trim().isNotEmpty ?? false)
        ? latestEvent!.note.trim()
        : (latestEvent?.status.trim().isNotEmpty ?? false)
            ? latestEvent!.status.trim()
            : order.tracking.courier.trim().isNotEmpty
                ? order.tracking.courier.trim()
                : AppI18n.t(
                    lang,
                    'Tap to view live delivery updates',
                    'ចុចដើម្បីមើលការតាមដានការដឹកជញ្ជូនផ្ទាល់',
                  );

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.id,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slate900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OrderStatusBadge(status: order.status, language: lang),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.slate600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          AppFormatters.formatUsd(order.total),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          AppI18n.t(lang, 'Track', 'តាមដាន'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoNotificationCard extends StatelessWidget {
  final PromoCodeModel promo;
  final String lang;
  final VoidCallback onCopy;

  const _PromoNotificationCard({
    required this.promo,
    required this.lang,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final isPercent = promo.type.toLowerCase() == 'percentage';
    final valueText = isPercent
        ? '${promo.value.round()}% OFF'
        : '${AppFormatters.formatUsd(promo.value)} OFF';
    final details = promo.description.trim().isNotEmpty
        ? promo.description.trim()
        : AppI18n.t(
            lang,
            'Apply at checkout to claim this discount.',
            'ប្រើកូដនេះពេលគិតលុយដើម្បីទទួលបានការបញ្ចុះតម្លៃ។',
          );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningLight.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.royalDeep,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.local_offer_rounded,
                  color: AppColors.limeBadge,
                  size: 16,
                ),
                const SizedBox(height: 3),
                Text(
                  valueText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  promo.code,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.slate700,
                    height: 1.3,
                  ),
                ),
                if (promo.minSubtotal > 0) ...[
                  const SizedBox(height: 3),
                  Text(
                    AppI18n.t(
                      lang,
                      'Min spend ${AppFormatters.formatUsd(promo.minSubtotal)}',
                      'ចំណាយអប្បបរមា ${AppFormatters.formatUsd(promo.minSubtotal)}',
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded, size: 15),
            label: Text(AppI18n.t(lang, 'Copy', 'ចម្លង')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
