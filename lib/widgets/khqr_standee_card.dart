import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/bank_app_launcher.dart';
import '../core/utils/formatters.dart';
import '../core/utils/i18n.dart';
import '../models/khqr_session.dart';

class KhqrStandeeCard extends StatefulWidget {
  final KhqrSession? session;
  final bool loading;
  final String? error;
  final String currency;
  final double totalUsd;
  final bool paidConfirmed;
  final String language;
  final ValueChanged<String> onCurrencyChanged;
  final VoidCallback onRefresh;
  final VoidCallback? onManualVerify;
  final bool verifyingManual;

  const KhqrStandeeCard({
    super.key,
    required this.session,
    required this.loading,
    required this.error,
    required this.currency,
    required this.totalUsd,
    required this.paidConfirmed,
    required this.language,
    required this.onCurrencyChanged,
    required this.onRefresh,
    this.onManualVerify,
    this.verifyingManual = false,
  });

  @override
  State<KhqrStandeeCard> createState() => _KhqrStandeeCardState();
}

class _KhqrStandeeCardState extends State<KhqrStandeeCard> {
  final GlobalKey _standeeCardKey = GlobalKey();
  Timer? _countdownTimer;
  int _secondsLeft = 300;

  @override
  void initState() {
    super.initState();
    _syncCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0 && widget.session != null && !widget.paidConfirmed) {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void didUpdateWidget(covariant KhqrStandeeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session?.transactionId != widget.session?.transactionId) {
      _syncCountdown();
    }
  }

  void _syncCountdown() {
    final exp = AppFormatters.parseDate(widget.session?.expiresAt);
    if (exp == null) {
      _secondsLeft = 300;
      return;
    }
    final diff = exp.difference(DateTime.now()).inSeconds;
    _secondsLeft = diff.clamp(0, 300);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final isKhr = widget.currency == 'KHR';
    final symbol = isKhr ? '៛' : '\$';
    final displayNumber = isKhr
        ? AppFormatters.formatKhr(widget.totalUsd).replaceAll(' ៛', '')
        : widget.totalUsd.toStringAsFixed(2);
    final isExpired = widget.session != null && _secondsLeft <= 0 && !widget.paidConfirmed;
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Currency Toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: ['USD', 'KHR'].map((code) {
                final selected = widget.currency == code;
                final label = code == 'USD'
                    ? AppI18n.t(lang, 'USD (\$)', 'ដុល្លារ (\$ USD)')
                    : AppI18n.t(lang, 'KHR (៛)', 'ប្រាក់រៀល (៛ KHR)');
                return InkWell(
                  onTap: (widget.loading || widget.paidConfirmed)
                      ? null
                      : () => widget.onCurrencyChanged(code),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.slate900 : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : AppColors.slate600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          // Official KHQR Standee Card
          RepaintBoundary(
            key: _standeeCardKey,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 320),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x180F172A),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Red Header Bar
                Container(
                  height: 46,
                  color: AppColors.khqrRed,
                  alignment: Alignment.center,
                  child: const Text(
                    'KHQR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.5,
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  child: Column(
                    children: [
                      // Merchant & Amount row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TECHTONIC STORE',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.slate600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      symbol,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.slate950,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        displayNumber,
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.slate950,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'ABA · Bakong · ACLEDA',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(color: AppColors.border, thickness: 1),
                      ),

                      // QR Stage
                      SizedBox(
                        width: 215,
                        height: 215,
                        child: _buildQrStage(symbol, isExpired, lang),
                      ),

                      const SizedBox(height: 10),
                      const Divider(color: AppColors.borderLight),
                      const SizedBox(height: 8),

                      // Footer Ref & ID
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Ref: ${widget.session?.billNumber ?? 'ORDER'}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontFamily: 'monospace',
                                color: AppColors.slate600,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.session?.bakongAccountId ?? 'seng_koemnan@bkrt',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontFamily: 'monospace',
                                color: AppColors.slate600,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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

          const SizedBox(height: 12),

          if (widget.session != null && !widget.paidConfirmed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer_outlined, size: 15, color: AppColors.khqrRed),
                  const SizedBox(width: 6),
                  Text(
                    '$mins:$secs',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: AppColors.slate900,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),

          // Actions Row
          Center(
            child: OutlinedButton.icon(
              onPressed: widget.loading ? null : widget.onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 15),
              label: Text(AppI18n.t(lang, 'New QR', 'QR ថ្មី')),
            ),
          ),

          if (widget.session != null && !widget.paidConfirmed) ...[
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppI18n.t(
                      lang,
                      'Pay Directly in Banking App',
                      'បើកកម្មវិធីធនាគារដើម្បីទូទាត់',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.slate600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _BankAppButton(
                    label: AppI18n.t(lang, 'Pay with ABA Mobile', 'ទូទាត់តាម ABA Mobile'),
                    icon: Icons.smartphone_rounded,
                    backgroundColor: const Color(0xFF003B8E),
                    enabled: !widget.loading && !isExpired,
                    onTap: () => _launchBank(CambodiaBankApp.aba, lang),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final bakongBtn = _BankAppButton(
                        label: AppI18n.t(lang, 'Open Bakong App', 'បើក Bakong App'),
                        icon: Icons.open_in_new_rounded,
                        backgroundColor: const Color(0xFFE31E24),
                        enabled: !widget.loading && !isExpired,
                        onTap: () => _launchBank(CambodiaBankApp.bakong, lang),
                      );
                      final acledaBtn = _BankAppButton(
                        label: AppI18n.t(lang, 'Open ACLEDA Mobile', 'បើក ACLEDA Mobile'),
                        icon: Icons.account_balance_rounded,
                        backgroundColor: const Color(0xFF16335B),
                        borderColor: const Color(0xFFE6B838),
                        iconColor: const Color(0xFFE6B838),
                        enabled: !widget.loading && !isExpired,
                        onTap: () => _launchBank(CambodiaBankApp.acleda, lang),
                      );
                      if (constraints.maxWidth >= 290) {
                        return Row(
                          children: [
                            Expanded(child: bakongBtn),
                            const SizedBox(width: 8),
                            Expanded(child: acledaBtn),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          bakongBtn,
                          const SizedBox(height: 8),
                          acledaBtn,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppI18n.t(
                      lang,
                      'ABA & Bakong open directly into payment. ACLEDA saves QR to Gallery for Scan QR -> Gallery.',
                      'ABA & Bakong បើកទូទាត់ផ្ទាល់។ ACLEDA រក្សាទុករូប QR ក្នុង Gallery ដើម្បី ស្កេន -> រើសរូបភាព។',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.slate500,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<Uint8List?> _captureStandeePngBytes() async {
    try {
      final boundary =
          _standeeCardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _launchBank(CambodiaBankApp app, String lang) async {
    final session = widget.session;
    final bakongUrl = (session?.deeplink ?? session?.bakongScheme)?.trim() ?? '';
    final hasValidBakongLink = bakongUrl.startsWith('https://') ||
        bakongUrl.startsWith('http://') ||
        bakongUrl.startsWith('bakong://');
    final needsGalleryImage = app == CambodiaBankApp.acleda ||
        (app == CambodiaBankApp.bakong && !hasValidBakongLink) ||
        (app == CambodiaBankApp.aba &&
            (session?.abaScheme?.trim().isEmpty ?? true) &&
            (session?.abaAndroidIntent?.trim().isEmpty ?? true));
    final pngBytes = needsGalleryImage ? await _captureStandeePngBytes() : null;

    final res = await BankAppLauncher.openBankApp(
      app,
      khqrString: session?.khqrString,
      bakongDeeplink: session?.deeplink ?? session?.bakongScheme ?? session?.bakongAndroidIntent,
      abaScheme: session?.abaScheme,
      abaAndroidIntent: session?.abaAndroidIntent,
      abaPaywayLink: session?.abaPaywayLink,
      qrImageBytes: pngBytes,
      billNumber: session?.billNumber,
    );
    if (!mounted) return;
    final String msg;
    if (res.directPaymentLink) {
      msg = AppI18n.t(
        lang,
        'Opening ${app.displayName} payment screen...',
        'កំពុងបើកផ្ទាំងទូទាត់ក្នុង ${app.displayName}...',
      );
    } else if (res.openedApp && res.savedQrImage) {
      msg = AppI18n.t(
        lang,
        'KHQR saved to Gallery! In ${app.displayName}, tap Scan QR -> Gallery.',
        'បានរក្សាទុករូប KHQR ក្នុង Gallery! ក្នុង ${app.displayName} ចុច ស្កេន QR -> រើសរូបភាព។',
      );
    } else if (res.openedApp) {
      msg = AppI18n.t(
        lang,
        'KHQR copied! Opening ${app.displayName}...',
        'បានចម្លង KHQR! កំពុងបើក ${app.displayName}...',
      );
    } else if (res.openedStore) {
      msg = AppI18n.t(
        lang,
        '${app.displayName} is not installed — opening Google Play Store.',
        'មិនទាន់ដំឡើង ${app.displayName} ទេ — កំពុងបើក Google Play Store។',
      );
    } else {
      msg = AppI18n.t(
        lang,
        'KHQR copied! Open ${app.displayName} to scan or paste.',
        'បានចម្លង KHQR! សូមបើក ${app.displayName} ដើម្បីទូទាត់។',
      );
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.royalDeep,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Text(
            msg,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
  }

  Widget _buildQrStage(String symbol, bool isExpired, String lang) {
    if (widget.loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.khqrRed),
            const SizedBox(height: 10),
            Text(
              AppI18n.t(lang, 'Generating KHQR...', 'កំពុងបង្កើតកូដ KHQR...'),
              style: const TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ],
        ),
      );
    }

    if (widget.error != null && widget.error!.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 32),
            const SizedBox(height: 8),
            Text(
              widget.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: AppColors.slate600),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: widget.onRefresh,
              child: Text(AppI18n.t(lang, 'Retry', 'ព្យាយាមម្តងទៀត')),
            ),
          ],
        ),
      );
    }

    if (widget.paidConfirmed) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 54),
            const SizedBox(height: 8),
            Text(
              AppI18n.t(lang, 'Payment Verified!', 'ទទួលការទូទាត់ជោគជ័យ!'),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: Color(0xFF065F46),
              ),
            ),
          ],
        ),
      );
    }

    final session = widget.session;
    if (session == null) return const SizedBox.shrink();

    Widget qrWidget;
    if (session.khqrString.isNotEmpty) {
      qrWidget = QrImageView(
        data: session.khqrString,
        version: QrVersions.auto,
        size: 210,
        backgroundColor: Colors.white,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: AppColors.slate900,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: AppColors.slate900,
        ),
      );
    } else if (session.qrDataUrl != null) {
      final bytes = AppFormatters.decodeBase64DataUrl(session.qrDataUrl);
      qrWidget = bytes != null
          ? Image.memory(bytes, fit: BoxFit.contain)
          : const Icon(Icons.qr_code_2_rounded, size: 150);
    } else {
      qrWidget = const Icon(Icons.qr_code_2_rounded, size: 150);
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: isExpired ? 0.2 : 1.0, child: qrWidget),
        if (!isExpired)
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.slate950,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Text(
              symbol,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
        if (isExpired)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppI18n.t(lang, 'QR Expired', 'QR ផុតកំណត់ហើយ'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.khqrRed),
                onPressed: widget.onRefresh,
                child: Text(AppI18n.t(lang, 'Refresh QR', 'បង្កើត QR ថ្មី')),
              ),
            ],
          ),
      ],
    );
  }
}

class _BankAppButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color? borderColor;
  final Color iconColor;
  final bool enabled;
  final VoidCallback onTap;

  const _BankAppButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    this.borderColor,
    this.iconColor = Colors.white,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? backgroundColor : backgroundColor.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: borderColor != null
                ? Border.all(
                    color: enabled ? borderColor! : borderColor!.withValues(alpha: 0.45),
                    width: 1.4,
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
