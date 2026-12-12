import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/order.dart';
import '../../state/app_state.dart';
import '../../widgets/delivery_map_card.dart';
import '../../widgets/order_stepper.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/tax_invoice_sheet.dart';

class OrderTrackingScreen extends StatefulWidget {
  final OrderModel? initialOrder;
  final String? initialOrderId;

  const OrderTrackingScreen({
    super.key,
    this.initialOrder,
    this.initialOrderId,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final _orderIdCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  OrderModel? _order;
  Timer? _pollTimer;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final store = context.read<StoreState>();
    _order = widget.initialOrder ??
        (store.orders.isNotEmpty && widget.initialOrderId == null
            ? store.orders.first
            : null);
    final initialLookupId = (widget.initialOrderId ?? _order?.id)?.trim();
    if (widget.initialOrderId != null) {
      _orderIdCtrl.text = widget.initialOrderId!;
    }
    if (initialLookupId != null && initialLookupId.isNotEmpty) {
      final hasInitialOrder = _order != null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _lookupOrder(initialLookupId, silent: hasInitialOrder);
        }
      });
    }
    _pollTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      final current = _order;
      if (!mounted || current == null || _loading) return;
      final status = current.status.toLowerCase();
      if (status == 'delivered' || status == 'cancelled') return;
      _lookupOrder(current.id, silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _orderIdCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupOrder(String rawId, {bool silent = false}) async {
    final cleanId = rawId.trim();
    if (cleanId.isEmpty) return;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final store = context.read<StoreState>();
      final contact = _contactCtrl.text.trim();
      final fetched = await store.orderService.fetchOrderById(
        cleanId,
        email: contact.contains('@') ? contact : null,
        phone: contact.isNotEmpty && !contact.contains('@') ? contact : null,
      );
      if (!mounted) return;
      if (fetched == null) {
        if (!silent) {
          setState(() => _error = 'Order "$cleanId" not found.');
        }
      } else {
        final previousStatus = _order?.status;
        setState(() {
          _order = fetched;
          _error = null;
        });
        if (previousStatus != fetched.status && store.isAuthenticated) {
          store.refreshOrders().catchError((_) {});
        }
      }
    } catch (e) {
      if (mounted && !silent) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted && !silent) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final order = _order;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Live Delivery Tracking', 'តាមដានការដឹកជញ្ជូន')),
        actions: [
          if (order != null)
            IconButton(
              tooltip: AppI18n.t(lang, 'Refresh', 'ធ្វើបច្ចុប្បន្នភាព'),
              onPressed: () => _lookupOrder(order.id),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 1080,
        child: RefreshIndicator(
          onRefresh: () async {
            if (_order != null) {
              await _lookupOrder(_order!.id);
            } else {
              await store.refreshOrders();
            }
          },
          child: ListView(
            padding: EdgeInsets.all(isWide ? 20 : 16),
            children: [
            _buildLookupCard(store, lang),
            if (order != null) ...[
              const SizedBox(height: 14),
              _buildStatusCard(order, lang),
              const SizedBox(height: 14),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: DeliveryMapCard(
                        orderStatus: order.status,
                        shippingAddress: order.shippingAddress,
                        language: lang,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (order.tracking.events.isNotEmpty) ...[
                            _buildActivityCard(order, lang),
                            const SizedBox(height: 14),
                          ],
                          _buildPackageCard(order, lang),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                DeliveryMapCard(
                  orderStatus: order.status,
                  shippingAddress: order.shippingAddress,
                  language: lang,
                ),
                if (order.tracking.events.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _buildActivityCard(order, lang),
                ],
                const SizedBox(height: 14),
                _buildPackageCard(order, lang),
              ],
            ],
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildLookupCard(StoreState store, String lang) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppI18n.t(lang, 'Lookup Order', 'ស្វែងរកការកុម្ម៉ង់'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _orderIdCtrl,
            decoration: InputDecoration(
              hintText: AppI18n.t(lang, 'Order ID (e.g. ORD-...)', 'លេខកូដកុម្ម៉ង់ (ORD-...)'),
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
            ),
          ),
          if (!store.isAuthenticated) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _contactCtrl,
              decoration: InputDecoration(
                hintText: AppI18n.t(
                  lang,
                  'Guest email or phone number',
                  'អ៊ីមែល ឬលេខទូរសព្ទ (សម្រាប់ភ្ញៀវ)',
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : () => _lookupOrder(_orderIdCtrl.text),
              child: Text(
                _loading
                    ? AppI18n.t(lang, 'Searching...', 'កំពុងស្វែងរក...')
                    : AppI18n.t(lang, 'Track Order', 'ស្វែងរក'),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusCard(OrderModel order, String lang) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  color: Color(0xFFD97706),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.tracking.courier} · ${order.tracking.estimatedDelivery}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OrderStatusBadge(status: order.status, language: lang),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  final code = order.tracking.trackingCode.isNotEmpty
                      ? order.tracking.trackingCode
                      : order.id;
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Copied $code')),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: Text(order.tracking.trackingCode.isNotEmpty
                    ? order.tracking.trackingCode
                    : order.id),
              ),
              ElevatedButton.icon(
                onPressed: () => TaxInvoiceSheet.show(context, order, lang),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                icon: const Icon(Icons.receipt_long_outlined, size: 15),
                label: Text(AppI18n.t(lang, 'Invoice', 'វិក្កយបត្រ')),
              ),
            ],
          ),
          const Divider(height: 22),
          OrderStepper(currentStatus: order.status, language: lang),
        ],
      ),
    );
  }

  Widget _buildActivityCard(OrderModel order, String lang) {
    return Container(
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
            AppI18n.t(lang, 'Shipment Activity', 'ប្រវត្តិដំណាក់កាលដឹកជញ្ជូន'),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
          const SizedBox(height: 12),
          ...order.tracking.events.reversed.map(
            (evt) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Icon(Icons.circle, size: 8, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppI18n.translateOrderStatus(evt.status, lang)} · ${evt.location}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                        ),
                        if (evt.note.isNotEmpty)
                          Text(evt.note, style: const TextStyle(fontSize: 12, color: AppColors.slate600)),
                        Text(
                          AppFormatters.formatDate(evt.timestamp, includeTime: true),
                          style: const TextStyle(fontSize: 11, color: AppColors.slate400),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackageCard(OrderModel order, String lang) {
    return Container(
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
            AppI18n.t(lang, 'Package Contents', 'ទំនិញក្នុងកញ្ចប់'),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
          const SizedBox(height: 10),
          ...order.items.map(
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
                        Text('Qty: ${item.quantity}', style: const TextStyle(fontSize: 11.5, color: AppColors.slate500)),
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
        ],
      ),
    );
  }
}
