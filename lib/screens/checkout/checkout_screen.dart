import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../models/khqr_session.dart';
import '../../models/order.dart';
import '../../models/shipping.dart';
import '../../models/user_profile.dart';
import '../../state/app_state.dart';
import '../../widgets/khqr_standee_card.dart';
import '../orders/order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController(text: 'Phnom Penh');
  final _postalCtrl = TextEditingController(text: '12000');

  int _step = 1; // 1 = Shipping, 2 = Bakong KHQR Payment
  String _selectedPartnerId = 'vireak_buntham';
  bool _saveAddress = false;
  String _currency = 'USD';

  bool _hasPrefilledAddress = false;
  bool _savedAccountAddressThisSession = false;

  KhqrSession? _khqrSession;
  bool _loadingQr = false;
  String? _qrError;
  bool _paidConfirmed = false;
  bool _verifyingManual = false;
  bool _placingOrder = false;
  String? _checkoutError;
  Timer? _pollTimer;
  bool _pollInFlight = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = context.read<StoreState>();
    _prefillFromUser(store);
    final partners = store.shippingConfig.enabledPartners;
    if (partners.isNotEmpty) {
      _selectedPartnerId = partners.first.id;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _step == 2 && _khqrSession != null && !_paidConfirmed) {
      unawaited(_runVerifyTick(_khqrSession!));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasPrefilledAddress) {
      final store = context.read<StoreState>();
      if (store.preferredCheckoutAddress != null || store.user != null) {
        _prefillFromUser(store, onlyIfEmpty: true);
      }
    }
  }

  void _prefillFromUser(StoreState store, {bool onlyIfEmpty = false}) {
    final user = store.user;
    final defAddr = store.preferredCheckoutAddress;
    if (user == null && defAddr == null) return;

    final resolvedName = (defAddr?.fullName.trim().isNotEmpty ?? false)
        ? defAddr!.fullName.trim()
        : (user?.fullName ?? '');
    final resolvedPhone = (defAddr?.phone.trim().isNotEmpty ?? false)
        ? defAddr!.phone.trim()
        : (user?.phone ?? '');
    final resolvedAddr = defAddr?.address.trim() ?? '';
    final resolvedCity = defAddr?.city.trim() ?? '';
    final resolvedProvince = (defAddr?.province.trim().isNotEmpty ?? false)
        ? defAddr!.province.trim()
        : 'Phnom Penh';
    final resolvedPostal = (defAddr?.postalCode.trim().isNotEmpty ?? false)
        ? defAddr!.postalCode.trim()
        : '12000';

    if (!onlyIfEmpty || _nameCtrl.text.trim().isEmpty) {
      _nameCtrl.text = resolvedName;
    }
    if (!onlyIfEmpty || _phoneCtrl.text.trim().isEmpty) {
      _phoneCtrl.text = resolvedPhone;
    }
    if (!onlyIfEmpty || _addressCtrl.text.trim().isEmpty) {
      _addressCtrl.text = resolvedAddr;
    }
    if (!onlyIfEmpty || _cityCtrl.text.trim().isEmpty) {
      _cityCtrl.text = resolvedCity;
    }
    if (!onlyIfEmpty || _provinceCtrl.text.trim().isEmpty || _provinceCtrl.text == 'Phnom Penh') {
      _provinceCtrl.text = resolvedProvince;
    }
    if (!onlyIfEmpty || _postalCtrl.text.trim().isEmpty || _postalCtrl.text == '12000') {
      _postalCtrl.text = resolvedPostal;
    }
    if (defAddr != null) {
      _saveAddress = true;
      _hasPrefilledAddress = true;
    }
  }

  Future<void> _goToPaymentStep(StoreState store) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_saveAddress) {
      final addrToSave = SavedAddress(
        id: '',
        title: 'Delivery Address',
        isDefault: true,
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        province: _provinceCtrl.text.trim().isNotEmpty
            ? _provinceCtrl.text.trim()
            : 'Phnom Penh',
        postalCode: _postalCtrl.text.trim().isNotEmpty
            ? _postalCtrl.text.trim()
            : '12000',
      );
      final synced = await store.persistCheckoutAddress(
        addrToSave,
        saveToAccount: true,
      );
      if (!mounted) return;
      _savedAccountAddressThisSession = synced;
    }
    setState(() => _step = 2);
    _initiateKhqr();
  }

  void _applySavedAddress(SavedAddress addr) {
    setState(() {
      _nameCtrl.text = addr.fullName;
      _phoneCtrl.text = addr.phone;
      _addressCtrl.text = addr.address;
      _cityCtrl.text = addr.city;
      _provinceCtrl.text = addr.province;
      _postalCtrl.text = addr.postalCode;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _postalCtrl.dispose();
    super.dispose();
  }

  double _checkoutTotal(StoreState store) {
    final fee = store.shippingConfig.resolveFee(_selectedPartnerId, store.subtotal).shippingFee;
    final val = (store.subtotal + fee - store.discountAmount).clamp(0.0, double.infinity);
    return (val * 100).round() / 100;
  }

  Future<void> _initiateKhqr() async {
    _pollTimer?.cancel();
    final store = context.read<StoreState>();
    final total = _checkoutTotal(store);
    if (total <= 0) {
      setState(() {
        _khqrSession = null;
        _loadingQr = false;
        _qrError = null;
      });
      return;
    }

    setState(() {
      _loadingQr = true;
      _qrError = null;
      _paidConfirmed = false;
    });

    try {
      final session = await store.paymentService.initiateKhqrPayment(
        currency: _currency,
        items: store.cart,
        promoCode: store.promoCode.isEmpty ? null : store.promoCode,
        deliveryPartner: _selectedPartnerId,
      );
      if (!mounted) return;
      setState(() {
        _khqrSession = session;
        _loadingQr = false;
      });
      _startPolling(session);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _qrError = e.toString();
        _loadingQr = false;
      });
    }
  }

  void _startPolling(KhqrSession session) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_runVerifyTick(session));
    });
  }

  Future<void> _runVerifyTick(KhqrSession session) async {
    if (!mounted || _paidConfirmed || _placingOrder || _pollInFlight || _step != 2) {
      return;
    }
    _pollInFlight = true;
    try {
      final store = context.read<StoreState>();
      final res = await store.paymentService.verifyKhqrPayment(
        transactionId: session.transactionId,
        md5Hash: session.md5Hash,
        abaMd5: session.abaPaywayMd5,
        txToken: session.txToken,
        mode: 'poll',
      );
      if (mounted && res.isPaid && !_paidConfirmed) {
        _pollTimer?.cancel();
        setState(() => _paidConfirmed = true);
        await _finalizeOrder(verifiedPayment: res);
      }
    } catch (_) {
      // Silent retry on next poll tick
    } finally {
      _pollInFlight = false;
    }
  }

  Future<void> _verifyManual() async {
    final session = _khqrSession;
    if (session == null) return;
    setState(() {
      _verifyingManual = true;
      _checkoutError = null;
    });
    try {
      final store = context.read<StoreState>();
      final res = await store.paymentService.verifyKhqrPayment(
        transactionId: session.transactionId,
        md5Hash: session.md5Hash,
        abaMd5: session.abaPaywayMd5,
        txToken: session.txToken,
        mode: 'manual',
      );
      if (!mounted) return;
      if (res.isPaid) {
        _pollTimer?.cancel();
        setState(() => _paidConfirmed = true);
        await _finalizeOrder(verifiedPayment: res);
      } else {
        setState(() {
          _checkoutError = res.message ?? 'Payment not detected yet. Scan and pay in your banking app first.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _checkoutError = e.toString());
    } finally {
      if (mounted) setState(() => _verifyingManual = false);
    }
  }

  Future<void> _finalizeOrder({KhqrVerifyResult? verifiedPayment}) async {
    if (_placingOrder) return;
    setState(() {
      _placingOrder = true;
      _checkoutError = null;
    });

    final store = context.read<StoreState>();
    try {
      final resolution = store.shippingConfig.resolveFee(_selectedPartnerId, store.subtotal);
      final partner = resolution.partner;
      final total = _checkoutTotal(store);

      final shippingAddr = ShippingAddress(
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: store.user?.email ?? '',
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        province: _provinceCtrl.text.trim(),
        postalCode: _postalCtrl.text.trim(),
        deliveryPartner: partner.id,
      );

      final order = await store.orderService.createOrder(
        items: store.cart,
        shippingAddress: shippingAddr,
        deliveryPartnerId: partner.id,
        deliveryPartnerName: partner.name,
        carrierWebsite: partner.website,
        estimatedDelivery: partner.eta,
        promoCode: store.promoCode.isEmpty ? null : store.promoCode,
        transactionId: total <= 0
            ? null
            : (verifiedPayment?.transactionId ?? _khqrSession?.transactionId),
        payerAccountName: verifiedPayment?.payerAccountName,
        paymentMethod: total <= 0
            ? 'Promo / Free Checkout (\$0.00)'
            : (_currency == 'KHR' ? 'KHQR Bakong (KHR)' : 'KHQR Bakong'),
      );

      if (_saveAddress && !_savedAccountAddressThisSession) {
        await store
            .persistCheckoutAddress(
              SavedAddress(
                id: '',
                title: 'Delivery Address',
                isDefault: true,
                fullName: shippingAddr.fullName,
                phone: shippingAddr.phone,
                address: shippingAddr.address,
                city: shippingAddr.city,
                province: shippingAddr.province,
                postalCode: shippingAddr.postalCode,
              ),
              saveToAccount: true,
            )
            .catchError((_) => false);
      }

      store.cacheOrder(order);
      store.clearCart();
      store.refreshOrders();

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrderSuccessScreen(order: order)),
      );
    } catch (e) {
      if (mounted) setState(() => _checkoutError = e.toString());
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final partners = store.shippingConfig.enabledPartners;
    final resolved = store.shippingConfig.resolveFee(_selectedPartnerId, store.subtotal);
    final total = _checkoutTotal(store);
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Checkout', 'ការទូទាត់')),
      ),
      body: store.cart.isEmpty
          ? Center(
              child: Text(AppI18n.t(lang, 'Your cart is empty.', 'កន្ត្រកទំនិញទទេ។')),
            )
          : AppResponsive.constrainedBody(
              maxWidth: 1040,
              child: ListView(
                padding: EdgeInsets.fromLTRB(isWide ? 20 : 16, 16, isWide ? 20 : 16, 40),
                children: [
                  // 3-Node Horizontal Circular Checkout Progress Bar
                  _CheckoutStepBar(
                    step: _step,
                    lang: lang,
                    onTapShipping: () {
                      _pollTimer?.cancel();
                      setState(() => _step = 1);
                    },
                    onTapPayment: () {
                      if (_step == 1) {
                        unawaited(_goToPaymentStep(store));
                      }
                    },
                  ),
                  const SizedBox(height: 18),

                  if (_step == 1)
                    Form(
                      key: _formKey,
                      child: isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: _buildAddressSection(store, lang),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      _buildCourierSection(partners, resolved, lang),
                                      const SizedBox(height: 14),
                                      _buildOrderSummaryCard(store, lang, resolved, total),
                                      const SizedBox(height: 16),
                                      _buildContinueButton(lang, total),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildAddressSection(store, lang),
                                const SizedBox(height: 14),
                                _buildCourierSection(partners, resolved, lang),
                                const SizedBox(height: 16),
                                _buildContinueButton(lang, total),
                              ],
                            ),
                    )
                  else ...[
                    if (_checkoutError != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          _checkoutError!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: _buildPaymentCard(lang, total),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 5,
                            child: _buildOrderSummaryCard(store, lang, resolved, total, includeDestination: true),
                          ),
                        ],
                      )
                    else ...[
                      _buildPaymentCard(lang, total),
                      const SizedBox(height: 14),
                      _buildOrderSummaryCard(store, lang, resolved, total),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildAddressSection(StoreState store, String lang) {
    final quickAddresses = (store.user != null && store.user!.savedAddresses.isNotEmpty)
        ? store.user!.savedAddresses
        : (store.preferredCheckoutAddress != null
            ? [store.preferredCheckoutAddress!]
            : const <SavedAddress>[]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (quickAddresses.isNotEmpty) ...[
          Text(
            AppI18n.t(lang, 'Saved Addresses', 'អាសយដ្ឋានដែលបានរក្សាទុក'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickAddresses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final addr = quickAddresses[idx];
                return ActionChip(
                  avatar: const Icon(Icons.location_on_outlined, size: 16),
                  label: Text('${addr.title} · ${addr.city}'),
                  onPressed: () => _applySavedAddress(addr),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppI18n.t(lang, 'Delivery Address', 'អាសយដ្ឋានដឹកជញ្ជូន'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: AppI18n.t(lang, 'Full Name *', 'ឈ្មោះពេញ *'),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: AppI18n.t(lang, 'Cambodia Phone *', 'លេខទូរស័ព្ទ *'),
                  hintText: '012 345 678',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Phone is required';
                  if (!AppValidators.isValidCambodiaPhone(v)) {
                    return 'Enter valid phone (e.g. 012 345 678)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressCtrl,
                decoration: InputDecoration(
                  labelText: AppI18n.t(lang, 'Street Address *', 'អាសយដ្ឋានផ្លូវ *'),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cityCtrl,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(lang, 'City / Khan *', 'ក្រុង / ខណ្ឌ *'),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _provinceCtrl,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(lang, 'Province', 'ខេត្ត / រាជធានី'),
                      ),
                    ),
                  ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  AppI18n.t(lang, 'Save to my address book', 'រក្សាទុកអាសយដ្ឋាននេះ'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                value: _saveAddress,
                onChanged: (v) => setState(() => _saveAddress = v == true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCourierSection(
    List<DeliveryPartner> partners,
    ({DeliveryPartner partner, double shippingFee, bool freeShippingApplied}) resolved,
    String lang,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppI18n.t(lang, 'Courier Partner', 'ក្រុមហ៊ុនដឹកជញ្ជូន'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          ...partners.map((partner) => _PartnerTile(
                partner: partner,
                selected: _selectedPartnerId == partner.id,
                freeApplied: resolved.freeShippingApplied,
                language: lang,
                onTap: () => setState(() => _selectedPartnerId = partner.id),
              )),
        ],
      ),
    );
  }

  Widget _buildContinueButton(String lang, double total) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => unawaited(_goToPaymentStep(context.read<StoreState>())),
        child: Text(
          '${AppI18n.t(lang, 'Continue to Payment', 'បន្តទៅការទូទាត់')} · ${AppFormatters.formatUsd(total)}',
        ),
      ),
    );
  }

  Widget _buildPaymentCard(String lang, double total) {
    if (total <= 0) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(Icons.celebration_rounded, color: AppColors.success, size: 40),
            const SizedBox(height: 8),
            Text(
              AppI18n.t(lang, 'Order Total is \$0.00!', 'សរុបទឹកប្រាក់គឺ \$0.00!'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _placingOrder ? null : () => _finalizeOrder(),
                child: Text(
                  _placingOrder
                      ? AppI18n.t(lang, 'Completing Order...', 'កំពុងបញ្ចប់ការកុម្ម៉ង់...')
                      : AppI18n.t(lang, 'Confirm & Complete Order', 'បញ្ជាក់ និងបញ្ចប់ការកុម្ម៉ង់'),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return KhqrStandeeCard(
      session: _khqrSession,
      loading: _loadingQr,
      error: _qrError,
      currency: _currency,
      totalUsd: total,
      paidConfirmed: _paidConfirmed,
      language: lang,
      verifyingManual: _verifyingManual || _placingOrder,
      onCurrencyChanged: (next) {
        setState(() => _currency = next);
        _initiateKhqr();
      },
      onRefresh: _initiateKhqr,
      onManualVerify: _verifyManual,
    );
  }

  Widget _buildOrderSummaryCard(
    StoreState store,
    String lang,
    ({DeliveryPartner partner, double shippingFee, bool freeShippingApplied}) resolved,
    double total, {
    bool includeDestination = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppI18n.t(lang, 'Order Summary', 'សង្ខេបការបញ្ជាទិញ'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          if (includeDestination && _addressCtrl.text.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_nameCtrl.text.trim()} · ${_phoneCtrl.text.trim()}\n${_addressCtrl.text.trim()}, ${_cityCtrl.text.trim()}, ${_provinceCtrl.text.trim()}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.slate600, height: 1.35),
              ),
            ),
          ],
          const SizedBox(height: 10),
          _OrderRow(AppI18n.t(lang, 'Subtotal', 'តម្លៃទំនិញ'), AppFormatters.formatUsd(store.subtotal)),
          const SizedBox(height: 5),
          _OrderRow(
            '${AppI18n.t(lang, 'Delivery', 'ដឹកជញ្ជូន')} (${resolved.partner.name})',
            resolved.shippingFee <= 0 ? 'FREE' : AppFormatters.formatUsd(resolved.shippingFee),
          ),
          if (store.discountAmount > 0) ...[
            const SizedBox(height: 5),
            _OrderRow(
              '${AppI18n.t(lang, 'Discount', 'បញ្ចុះតម្លៃ')} (${store.promoCode})',
              '-${AppFormatters.formatUsd(store.discountAmount)}',
            ),
          ],
          const Divider(height: 18),
          _OrderRow(
            AppI18n.t(lang, 'Total Due', 'សរុបត្រូវទូទាត់'),
            '${AppFormatters.formatUsd(total)} (${AppFormatters.formatKhr(total)})',
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _CheckoutStepBar extends StatelessWidget {
  final int step;
  final String lang;
  final VoidCallback onTapShipping;
  final VoidCallback onTapPayment;

  const _CheckoutStepBar({
    required this.step,
    required this.lang,
    required this.onTapShipping,
    required this.onTapPayment,
  });

  @override
  Widget build(BuildContext context) {
    final step1Done = step > 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _StepNode(
            number: '1',
            label: AppI18n.t(lang, 'Shipping', 'ដឹកជញ្ជូន'),
            done: step1Done,
            active: step == 1,
            onTap: onTapShipping,
          ),
          Expanded(
            child: Container(
              height: 2.5,
              margin: const EdgeInsets.only(bottom: 18, left: 6, right: 6),
              color: step >= 2 ? AppColors.primary : AppColors.border,
            ),
          ),
          _StepNode(
            number: '2',
            label: AppI18n.t(lang, 'Payment', 'ទូទាត់'),
            done: false,
            active: step == 2,
            onTap: onTapPayment,
          ),
          Expanded(
            child: Container(
              height: 2.5,
              margin: const EdgeInsets.only(bottom: 18, left: 6, right: 6),
              color: AppColors.border,
            ),
          ),
          _StepNode(
            number: '3',
            label: AppI18n.t(lang, 'Confirm', 'បញ្ជាក់'),
            done: false,
            active: false,
            onTap: null,
          ),
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final String number;
  final String label;
  final bool done;
  final bool active;
  final VoidCallback? onTap;

  const _StepNode({
    required this.number,
    required this.label,
    required this.done,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final filled = done || active;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: filled ? AppColors.primary : AppColors.surfaceMuted,
              shape: BoxShape.circle,
              border: Border.all(
                color: filled ? AppColors.primary : AppColors.border,
              ),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : Text(
                    number,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: filled ? Colors.white : AppColors.slate500,
                    ),
                  ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: filled ? FontWeight.w800 : FontWeight.w600,
              color: filled ? AppColors.primary : AppColors.slate500,
            ),
          ),
        ],
      ),
    );
  }
}

class _PartnerTile extends StatelessWidget {
  final DeliveryPartner partner;
  final bool selected;
  final bool freeApplied;
  final String language;
  final VoidCallback onTap;

  const _PartnerTile({
    required this.partner,
    required this.selected,
    required this.freeApplied,
    required this.language,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.slate400,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language == 'km' ? partner.khmerName : partner.name,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  Text(
                    '${language == 'km' ? partner.badgeKm : partner.badge} · ${language == 'km' ? partner.etaKm : partner.eta}',
                    style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                  ),
                ],
              ),
            ),
            Text(
              (freeApplied || partner.fee <= 0) ? 'FREE' : AppFormatters.formatUsd(partner.fee),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: (freeApplied || partner.fee <= 0) ? AppColors.success : AppColors.slate900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _OrderRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13.5 : 12,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
              color: bold ? AppColors.slate900 : AppColors.slate600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: bold ? 14 : 12.5,
              fontWeight: FontWeight.w800,
              color: bold ? AppColors.primary : AppColors.slate900,
            ),
          ),
        ),
      ],
    );
  }
}
