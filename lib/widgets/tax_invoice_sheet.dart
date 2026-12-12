import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/i18n.dart';
import '../models/order.dart';

class TaxInvoiceSheet extends StatefulWidget {
  final OrderModel order;
  final String language;

  const TaxInvoiceSheet({
    super.key,
    required this.order,
    required this.language,
  });

  static Future<void> show(BuildContext context, OrderModel order, String language) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              child: TaxInvoiceSheet(order: order, language: language),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<TaxInvoiceSheet> createState() => _TaxInvoiceSheetState();
}

class _TaxInvoiceSheetState extends State<TaxInvoiceSheet> {
  static const MethodChannel _channel = MethodChannel('store.techtonic/bank_launcher');
  final GlobalKey _invoiceKey = GlobalKey();
  bool _downloading = false;

  Future<void> _downloadInvoice() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      final boundary = _invoiceKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Invoice preview is not ready yet.');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List();
      if (bytes == null || bytes.isEmpty) {
        throw StateError('Failed to encode invoice image.');
      }

      final safeId = widget.order.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final fileName = 'TechTonic_$safeId.png';
      final savedPath = await _channel.invokeMethod<String>(
        'saveInvoicePng',
        {
          'bytes': bytes,
          'fileName': fileName,
        },
      );

      if (!mounted) return;
      final locationLabel = savedPath ?? 'Pictures/TechTonic/$fileName';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.royalDeep,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            content: Text(
              AppI18n.t(
                widget.language,
                'Invoice saved to $locationLabel',
                'បានទាញយកវិក្កយបត្រទៅក្នុង Gallery ($locationLabel)',
              ),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.danger,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            content: Text(
              AppI18n.t(
                widget.language,
                'Could not save invoice: $e',
                'មិនអាចទាញយកវិក្កយបត្របានទេ៖ $e',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final language = widget.language;
    final addr = order.shippingAddress;
    final fullAddress = [addr.address, addr.city, addr.province, addr.postalCode]
        .where((s) => s.trim().isNotEmpty)
        .join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Header Actions
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                AppI18n.t(language, 'Official Tax Invoice', 'វិក្កយបត្រពន្ធផ្លូវការ'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: AppI18n.t(language, 'Download Invoice', 'ទាញយកវិក្កយបត្រ'),
                  onPressed: _downloading ? null : _downloadInvoice,
                  icon: const Icon(Icons.download_rounded, size: 21, color: AppColors.primary),
                ),
                IconButton(
                  tooltip: AppI18n.t(language, 'Copy Order ID', 'ចម្លងលេខកូដ'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: order.id));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Copied ${order.id}')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 19),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Formal Invoice Box wrapped in RepaintBoundary for crisp PNG export
        RepaintBoundary(
          key: _invoiceKey,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.slate400),
              color: Colors.white,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset('assets/images/techtonic-crest.png', width: 34, height: 34),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.asset('assets/images/techtonic-script-orange.png', height: 22),
                          const Text(
                            'OFFICIAL HARDWARE STORE',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    border: Border(left: BorderSide(color: AppColors.slate900, width: 3.5)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppConfig.storeAddressEn, style: TextStyle(fontSize: 11.5)),
                      Text('Tel: ${AppConfig.storePhone} · VAT TIN: ${AppConfig.vatTin}',
                          style: TextStyle(fontSize: 11, fontFamily: 'monospace')),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _InvoiceField(label: AppI18n.t(language, 'Invoice No:', 'លេខវិក្កយបត្រ៖'), value: order.id, mono: true),
                _InvoiceField(label: AppI18n.t(language, 'Date:', 'កាលបរិច្ឆេទ៖'), value: AppFormatters.formatDate(order.createdAt)),
                _InvoiceField(label: AppI18n.t(language, 'Customer:', 'អតិថិជន៖'), value: addr.fullName),
                _InvoiceField(label: AppI18n.t(language, 'Phone:', 'ទូរស័ព្ទ៖'), value: addr.phone, mono: true),
                _InvoiceField(label: AppI18n.t(language, 'Address:', 'ទីតាំងដឹក៖'), value: fullAddress),

                const SizedBox(height: 12),
                Container(
                  color: AppColors.slate900,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text('QTY', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        child: Text('DESCRIPTION', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                      ),
                      Text('TOTAL', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                ...order.items.map(
                  (item) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: const BoxDecoration(
                      border: Border(
                        left: BorderSide(color: AppColors.border),
                        right: BorderSide(color: AppColors.border),
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                            '${item.quantity}',
                            style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                              if (item.variant != null && item.variant!.isNotEmpty)
                                Text(item.variant!, style: const TextStyle(fontSize: 10.5, color: AppColors.slate500)),
                            ],
                          ),
                        ),
                        Text(
                          AppFormatters.formatUsd(item.lineTotal),
                          style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                _TotalRow(label: AppI18n.t(language, 'Subtotal', 'តម្លៃរាយសរុប'), value: AppFormatters.formatUsd(order.subtotal)),
                _TotalRow(
                  label: AppI18n.t(language, 'Delivery', 'ថ្លៃដឹកជញ្ជូន'),
                  value: order.shippingFee <= 0 ? 'FREE' : AppFormatters.formatUsd(order.shippingFee),
                ),
                if (order.discount > 0)
                  _TotalRow(label: AppI18n.t(language, 'Discount', 'បញ្ចុះតម្លៃ'), value: '-${AppFormatters.formatUsd(order.discount)}'),
                const Divider(height: 14),
                _TotalRow(label: AppI18n.t(language, 'Total (USD)', 'សរុប (USD)'), value: AppFormatters.formatUsd(order.total), bold: true),
                _TotalRow(label: AppI18n.t(language, 'Total (KHR)', 'សរុប (KHR)'), value: AppFormatters.formatKhr(order.total)),
                const SizedBox(height: 10),
                Text(
                  '${AppI18n.t(language, 'Payment:', 'ទូទាត់៖')} ${order.paymentMethod} (${order.paymentStatus}) · ${order.tracking.courier}',
                  style: const TextStyle(fontSize: 11, color: AppColors.slate600),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _downloading ? null : _downloadInvoice,
          icon: _downloading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.download_rounded, size: 18),
          label: Text(
            _downloading
                ? AppI18n.t(language, 'Saving PNG...', 'កំពុងរក្សាទុក...')
                : AppI18n.t(language, 'Download Invoice', 'ទាញយកវិក្កយបត្រ (PNG)'),
          ),
        ),
      ],
    );
  }
}

class _InvoiceField extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;

  const _InvoiceField({required this.label, required this.value, this.mono = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.slate600)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11.5,
                fontFamily: mono ? 'monospace' : null,
                fontWeight: FontWeight.w700,
                color: AppColors.slate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _TotalRow({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13 : 12,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: bold ? 14 : 12,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
