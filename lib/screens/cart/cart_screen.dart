import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/cart_item.dart';
import '../../state/app_state.dart';
import '../../widgets/smart_image.dart';
import '../auth/auth_screen.dart';
import '../checkout/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final VoidCallback onExploreShop;

  const CartScreen({super.key, required this.onExploreShop});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _promoCtrl = TextEditingController();
  bool _applyingPromo = false;

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyCode(StoreState store, String code) async {
    setState(() => _applyingPromo = true);
    final res = await store.applyPromo(code);
    if (!mounted) return;
    setState(() => _applyingPromo = false);
    if (res.success) {
      _promoCtrl.clear();
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(res.message)));
  }

  Future<void> _proceedToCheckout(StoreState store) async {
    if (!store.isAuthenticated) {
      final signedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
      if (signedIn != true || !mounted) return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final items = store.cart;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 760;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.slate950,
        title: Text(AppI18n.t(lang, 'My Cart', 'កន្ត្រករបស់ខ្ញុំ')),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: AppI18n.t(lang, 'Clear Cart', 'សម្អាតកន្ត្រក'),
              onPressed: store.clearCart,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.slate700),
            ),
        ],
      ),

      
      body: items.isEmpty
          ? _buildEmptyState(lang)
          : AppResponsive.constrainedBody(
              child: isWide
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildShippingBanner(store, lang),
                                _buildCartHeader(store, lang, items),
                                ...items.map((item) => _buildCartItemCard(store, lang, item)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildPromoCard(store, lang),
                                const SizedBox(height: 12),
                                _buildTotalsCard(store, lang),
                                const SizedBox(height: 14),
                                _buildCheckoutButton(store, lang),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                      children: [
                        _buildShippingBanner(store, lang),
                        _buildCartHeader(store, lang, items),
                        ...items.map((item) => _buildCartItemCard(store, lang, item)),
                        const SizedBox(height: 8),
                        _buildPromoCard(store, lang),
                        const SizedBox(height: 12),
                        _buildTotalsCard(store, lang),
                      ],
                    ),
            ),
      bottomNavigationBar: items.isEmpty || isWide
          ? null
          : Container(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.of(context).padding.bottom + 10,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: _buildCheckoutButton(store, lang),
            ),
    );
  }

  Widget _buildEmptyState(String lang) {
    return AppResponsive.constrainedBody(
      maxWidth: 520,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primarySoft, Color(0xFFE0E7FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    size: 36,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppI18n.t(lang, 'Your shopping cart is empty', 'កន្ត្រកទំនិញរបស់អ្នកនៅទទេ'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  AppI18n.t(
                    lang,
                    'Explore beryllium audio, wearables, and GaN chargers.',
                    'ស្វែងរកកាសស្តាប់ នាឡិកាឆ្លាតវៃ និងឆ្នាំងសាក GaN។',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.slate500, height: 1.4),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: widget.onExploreShop,
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: Text(AppI18n.t(lang, 'Start Shopping', 'ចាប់ផ្តើមទិញទំនិញ')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShippingBanner(StoreState store, String lang) {
    final threshold = store.shippingConfig.freeShippingThreshold;
    if (threshold <= 0) return const SizedBox.shrink();

    final unlocked = store.subtotal >= threshold;
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: unlocked ? AppColors.successLight : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (unlocked ? AppColors.success : AppColors.primary).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                unlocked ? Icons.check_circle_rounded : Icons.local_shipping_outlined,
                size: 17,
                color: unlocked ? AppColors.success : AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  unlocked
                      ? AppI18n.t(lang, 'You unlocked Free Express Delivery!', 'អ្នកទទួលបានការដឹកជញ្ជូនឥតគិតថ្លៃ!')
                      : AppI18n.t(
                          lang,
                          'Add ${AppFormatters.formatUsd(threshold - store.subtotal)} more for Free Delivery',
                          'បន្ថែម ${AppFormatters.formatUsd(threshold - store.subtotal)} ទៀតដើម្បីដឹកជញ្ជូនឥតគិតថ្លៃ',
                        ),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: unlocked ? const Color(0xFF065F46) : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (store.subtotal / threshold).clamp(0.0, 1.0),
              minHeight: 6,
              color: unlocked ? AppColors.success : AppColors.primary,
              backgroundColor: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartHeader(StoreState store, String lang, List<CartItem> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${AppI18n.t(lang, 'Shopping Bag', 'កន្ត្រកទំនិញ')} (${store.cartCount})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: AppColors.slate950,
              ),
            ),
          ),
          if (items.length > 1)
            TextButton.icon(
              onPressed: store.clearCart,
              icon: const Icon(Icons.delete_sweep_outlined, size: 17, color: AppColors.slate500),
              label: Text(
                AppI18n.t(lang, 'Clear All', 'សម្អាតទាំងអស់'),
                style: const TextStyle(fontSize: 12, color: AppColors.slate600),
              ),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard(StoreState store, String lang, CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.check_box_rounded, color: AppColors.primary, size: 21),
          const SizedBox(width: 10),
          Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F5F9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: SmartImage(source: item.image),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          height: 1.25,
                          color: AppColors.slate950,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => store.removeFromCart(item.id, variant: item.variant),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.slate400),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    item.variant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppFormatters.formatUsd(item.lineTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: AppColors.slate950,
                            ),
                          ),
                          if (item.quantity > 1)
                            Text(
                              '${AppFormatters.formatUsd(item.price)} / ${AppI18n.t(lang, 'each', 'ឯកតា')}',
                              style: const TextStyle(fontSize: 10.5, color: AppColors.slate500),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StepperBtn(
                            icon: Icons.remove_rounded,
                            onTap: () => store.updateCartQuantity(
                              item.id,
                              item.variant,
                              item.quantity - 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '${item.quantity}',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                            ),
                          ),
                          _StepperBtn(
                            icon: Icons.add_rounded,
                            onTap: () => store.updateCartQuantity(
                              item.id,
                              item.variant,
                              item.quantity + 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoCard(StoreState store, String lang) {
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
          Row(
            children: [
              const Icon(Icons.local_offer_outlined, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                AppI18n.t(lang, 'Promo Code', 'កូដបញ្ចុះតម្លៃ'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (store.promoCode.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, size: 17, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${store.promoCode} (-${AppFormatters.formatUsd(store.discountAmount)})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF065F46),
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: store.removePromo,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promoCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: AppI18n.t(lang, 'Enter code (e.g. TECH10)', 'បញ្ចូលកូដ (ឧ. TECH10)'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _applyingPromo ? null : () => _applyCode(store, _promoCtrl.text),
                  child: Text(
                    _applyingPromo ? '...' : AppI18n.t(lang, 'Apply', 'ប្រើ'),
                  ),
                ),
              ],
            ),
            if (store.activePromos.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: store.activePromos.map((p) {
                  return ActionChip(
                    label: Text(p.code, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    onPressed: () => _applyCode(store, p.code),
                  );
                }).toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildTotalsCard(StoreState store, String lang) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppI18n.t(lang, 'Order Summary', 'សង្ខេបការបញ្ជាទិញ'),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
          ),
          const SizedBox(height: 12),
          _SummaryLine(
            label: AppI18n.t(lang, 'Subtotal', 'តម្លៃទំនិញសរុប'),
            value: AppFormatters.formatUsd(store.subtotal),
          ),
          const SizedBox(height: 8),
          _SummaryLine(
            label: AppI18n.t(lang, 'Est. Delivery', 'ថ្លៃដឹកជញ្ជូនប៉ាន់ស្មាន'),
            value: store.defaultShippingFee <= 0
                ? AppI18n.t(lang, 'FREE', 'ឥតគិតថ្លៃ')
                : AppFormatters.formatUsd(store.defaultShippingFee),
            valueColor: store.defaultShippingFee <= 0 ? AppColors.success : null,
          ),
          if (store.discountAmount > 0) ...[
            const SizedBox(height: 8),
            _SummaryLine(
              label: '${AppI18n.t(lang, 'Discount', 'បញ្ចុះតម្លៃ')} (${store.promoCode})',
              value: '-${AppFormatters.formatUsd(store.discountAmount)}',
              valueColor: AppColors.success,
            ),
          ],
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  AppI18n.t(lang, 'Estimated Total', 'សរុបប៉ាន់ស្មាន'),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppFormatters.formatUsd(store.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 19,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    AppFormatters.formatKhr(store.total),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.slate500),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutButton(StoreState store, String lang) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _proceedToCheckout(store),
        icon: const Icon(Icons.lock_outline_rounded, size: 18),
        label: Text(
          '${AppI18n.t(lang, 'Proceed to Checkout', 'បន្តទៅការទូទាត់')} · ${AppFormatters.formatUsd(store.total)}',
        ),
      ),
    );
  }
}

class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Icon(icon, size: 16, color: AppColors.slate700),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryLine({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.slate600)),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.slate900,
          ),
        ),
      ],
    );
  }
}
