import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_header.dart';
import '../../widgets/language_flag_pill.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _editApiUrl(BuildContext context, StoreState store) async {
    final ctrl = TextEditingController(text: store.apiBaseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('API Base URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default: https://e-commerce-sigma-tawny.vercel.app/api\nLocal emulator: http://10.0.2.2:5000/api',
              style: TextStyle(fontSize: 11.5, color: AppColors.slate500),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(hintText: 'https://.../api'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await store.updateApiBaseUrl('');
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Reset Default'),
          ),
          ElevatedButton(
            onPressed: () async {
              await store.updateApiBaseUrl(ctrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;

    final features = [
      (
        icon: Icons.headphones_rounded,
        title: AppI18n.t(lang, 'Studio Acoustics', 'ប្រព័ន្ធសំឡេងលំដាប់ខ្ពស់'),
        desc: AppI18n.t(lang, 'Benchmark-tested audio & smart wearables', 'តេស្តគុណភាព និងស្ដង់ដារអន្តរជាតិ'),
      ),
      (
        icon: Icons.local_shipping_rounded,
        title: AppI18n.t(lang, 'Same-Day Express', 'ដឹកជញ្ជូនរហ័ស'),
        desc: AppI18n.t(lang, 'Phnom Penh & 25 provinces via VET / Grab', 'ដឹកជញ្ជូនទូទាំង ២៥ ខេត្ត-ក្រុង'),
      ),
      (
        icon: Icons.qr_code_2_rounded,
        title: AppI18n.t(lang, 'Instant KHQR', 'ទូទាត់ KHQR ភ្លាមៗ'),
        desc: AppI18n.t(lang, 'Verified Bakong USD/KHR auto-settlement', 'គាំទ្រ ABA, Bakong & ACLEDA'),
      ),
      (
        icon: Icons.verified_user_rounded,
        title: AppI18n.t(lang, 'Official Warranty', 'ធានាផ្លូវការ ១ ឆ្នាំ'),
        desc: AppI18n.t(lang, '12-month local hardware replacement cover', 'ប្តូរថ្មីជូនពេលមានបញ្ហាបច្ចេកទេស'),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Pinned Royal Navy Top Navbar
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [AppColors.royalDeep, AppColors.royalMid],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: AppResponsive.constrainedBody(
                  maxWidth: 820,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: AppI18n.t(lang, 'Back', 'ត្រឡប់ក្រោយ'),
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TechTonicBrandLogo(compact: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const LanguageFlagPill(darkSurface: true),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Royal Navy Brand Hero Banner + Curved Transition Cap
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: AppColors.royalHeaderGradient,
                    ),
                    child: Column(
                      children: [
                        AppResponsive.constrainedBody(
                          maxWidth: 820,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(
                              AppI18n.t(
                                lang,
                                'Engineered for the Modern Digital Lifestyle',
                                'រចនាឡើងសម្រាប់របៀបរស់នៅបែបឌីជីថលសម័យថ្មី',
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                height: 1.2,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              AppI18n.t(
                                lang,
                                'Founded in Phnom Penh to provide engineers, creators, and professionals with benchmark-tested electronics, ergonomic peripherals, and studio-grade acoustics.',
                                'បង្កើតឡើងនៅភ្នំពេញ ដើម្បីផ្គត់ផ្គង់គ្រឿងអេឡិចត្រូនិចគុណភាពខ្ពស់ សម្ភារៈតុធ្វើការ និងប្រព័ន្ធសំឡេងលំដាប់ស្ទូឌីយោ។',
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _HeroBadgeChip(
                                  icon: Icons.verified_rounded,
                                  label: AppI18n.t(lang, '100% Authentic', 'ផលិតផលសុទ្ធ 100%'),
                                ),
                                _HeroBadgeChip(
                                  icon: Icons.shield_outlined,
                                  label: AppI18n.t(lang, '1-Yr Warranty', 'ធានា ១ ឆ្នាំ'),
                                ),
                                _HeroBadgeChip(
                                  icon: Icons.qr_code_scanner_rounded,
                                  label: AppI18n.t(lang, 'NBC Bakong KHQR', 'Bakong KHQR ផ្លូវការ'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      height: 22,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                      ),
                    ),
                  ],
                ),
              ),

            // 2. Main Content Body
            AppResponsive.constrainedBody(
              maxWidth: 820,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Why TechTonic 2x2 Feature Grid
                    Text(
                      AppI18n.t(lang, 'Why Choose TechTonic', 'ហេតុអ្វីជ្រើសរើស TechTonic'),
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.slate950,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 600 ? 4 : 2;
                        final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: features.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: (116 * textScale).ceilToDouble(),
                          ),
                          itemBuilder: (_, idx) {
                            final item = features[idx];
                            return Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppColors.softCardShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(item.icon, size: 18, color: AppColors.primary),
                                  ),
                                  const Spacer(),
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.slate950,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.desc,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.slate500,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // Flagship Experience Center Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppColors.softCardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppI18n.t(
                                        lang,
                                        'Flagship Experience Center',
                                        'សាខាធំភ្នំពេញ',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15.5,
                                        color: AppColors.slate950,
                                      ),
                                    ),
                                    Text(
                                      AppI18n.t(
                                        lang,
                                        'Mon – Sun · 8:30 AM – 8:00 PM',
                                        'ច័ន្ទ – អាទិត្យ · ៨:៣០ ព្រឹក – ៨:០០ យប់',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.slate500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 22),
                          _InfoRow(
                            Icons.location_on_outlined,
                            lang == 'km' ? AppConfig.storeAddressKm : AppConfig.storeAddressEn,
                          ),
                          const SizedBox(height: 8),
                          const _InfoRow(Icons.phone_outlined, AppConfig.storePhone),
                          const SizedBox(height: 8),
                          const _InfoRow(Icons.email_outlined, AppConfig.storeEmail),
                          const SizedBox(height: 8),
                          const _InfoRow(Icons.receipt_long_outlined, 'VAT TIN: ${AppConfig.vatTin}'),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _ActionContactChip(
                                icon: Icons.call_outlined,
                                label: AppI18n.t(lang, 'Call', 'ហៅទូរស័ព្ទ'),
                                onTap: () => _launchExternal('tel:${AppConfig.storePhone.replaceAll(' ', '')}'),
                              ),
                              _ActionContactChip(
                                icon: Icons.email_outlined,
                                label: AppI18n.t(lang, 'Email', 'អ៊ីមែល'),
                                onTap: () => _launchExternal('mailto:${AppConfig.storeEmail}'),
                              ),
                              _ActionContactChip(
                                icon: Icons.send_rounded,
                                label: 'Telegram',
                                onTap: () => _launchExternal(AppConfig.telegramSupportUrl),
                              ),
                              _ActionContactChip(
                                icon: Icons.map_outlined,
                                label: AppI18n.t(lang, 'Google Map', 'ផែនទី'),
                                onTap: () => _launchExternal(
                                  'https://www.google.com/maps/search/?api=1&query=11.5564,104.9160',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Backend API Connection Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppColors.softCardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.cloud_done_outlined,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Backend API Connection',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: AppColors.slate950,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: store.apiOnline ? AppColors.successLight : AppColors.dangerLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: store.apiOnline ? AppColors.success : AppColors.danger,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      store.apiOnline ? 'ONLINE' : 'OFFLINE',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: store.apiOnline ? AppColors.success : AppColors.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              store.apiBaseUrl,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11.5,
                                color: AppColors.slate700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _editApiUrl(context, store),
                            icon: const Icon(Icons.tune_rounded, size: 17),
                            label: Text(
                              AppI18n.t(
                                lang,
                                'Configure API Endpoint',
                                'កំណត់ទីតាំង API',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    Text(
                      'TechTonic Store Mobile · v1.0.0 · Phnom Penh, Cambodia',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.slate400,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBadgeChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroBadgeChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppColors.gold),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionContactChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionContactChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, color: AppColors.slate700),
          ),
        ),
      ],
    );
  }
}
