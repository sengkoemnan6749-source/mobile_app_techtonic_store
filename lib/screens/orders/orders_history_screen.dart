import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../state/app_state.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/tax_invoice_sheet.dart';
import 'order_tracking_screen.dart';

class OrdersHistoryScreen extends StatefulWidget {
  const OrdersHistoryScreen({super.key});

  @override
  State<OrdersHistoryScreen> createState() => _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends State<OrdersHistoryScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<StoreState>().refreshOrders();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final query = _searchCtrl.text.trim().toLowerCase();

    final filtered = store.orders.where((ord) {
      if (query.isEmpty) return true;
      return ord.id.toLowerCase().contains(query) ||
          ord.status.toLowerCase().contains(query) ||
          ord.items.any((i) => i.name.toLowerCase().contains(query));
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Order History', 'ប្រវត្តិការកុម្ម៉ង់')),
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 820,
        child: Column(
          children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: AppI18n.t(lang, 'Search by order ID or item...', 'ស្វែងរកតាមលេខកូដ ឬឈ្មោះទំនិញ...'),
                prefixIcon: const Icon(Icons.search_rounded, size: 19),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: store.refreshOrders,
              child: filtered.isEmpty
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(48),
                          child: Column(
                            children: [
                              const Icon(Icons.inventory_2_outlined, size: 46, color: AppColors.slate400),
                              const SizedBox(height: 12),
                              Text(
                                AppI18n.t(lang, 'No orders found', 'មិនមានការកុម្ម៉ង់ទេ'),
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final ord = filtered[idx];
                        final firstItem = ord.items.isNotEmpty ? ord.items.first : null;
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                    Expanded(
                                      child: Text(
                                        ord.id,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  OrderStatusBadge(status: ord.status, language: lang),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (firstItem != null)
                                    Container(
                                      width: 46,
                                      height: 46,
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: SmartImage(source: firstItem.image),
                                    ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          firstItem?.name ?? 'TechTonic Hardware',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                        ),
                                        Text(
                                          '${AppFormatters.formatDate(ord.createdAt)} · ${ord.items.length} ${AppI18n.t(lang, 'item(s)', 'មុខទំនិញ')}',
                                          style: const TextStyle(fontSize: 11.5, color: AppColors.slate500),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppFormatters.formatUsd(ord.total),
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                                  ),
                                ],
                              ),
                              const Divider(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => OrderTrackingScreen(initialOrder: ord),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.local_shipping_outlined, size: 16),
                                      label: Text(AppI18n.t(lang, 'Track', 'តាមដាន')),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => TaxInvoiceSheet.show(context, ord, lang),
                                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                                      label: Text(AppI18n.t(lang, 'Invoice', 'វិក្កយបត្រ')),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}
