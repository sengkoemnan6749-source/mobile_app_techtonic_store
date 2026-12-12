import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_header.dart';
import '../../widgets/language_flag_pill.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/status_badge.dart';
import '../auth/auth_screen.dart';
import '../orders/order_tracking_screen.dart';
import '../orders/orders_history_screen.dart';
import 'about_screen.dart';
import 'addresses_screen.dart';
import 'security_2fa_screen.dart';
import 'support_screen.dart';
import 'wishlist_screen.dart';

class AccountScreen extends StatelessWidget {
  final VoidCallback? onOpenCart;

  const AccountScreen({super.key, this.onOpenCart});

  Future<void> _openEditProfile(BuildContext context, StoreState store) async {
    final user = store.user;
    if (user == null) return;
    final lang = store.language;
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phone);
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppI18n.t(lang, 'Edit Profile', 'កែប្រែព័ត៌មានគណនី'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: AppI18n.t(lang, 'Full Name', 'ឈ្មោះពេញ')),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: AppI18n.t(lang, 'Phone Number', 'លេខទូរស័ព្ទ')),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheet(() => saving = true);
                              try {
                                await store.updateUserProfile(
                                  fullName: nameCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                );
                                if (ctx.mounted) Navigator.of(ctx).pop();
                              } catch (e) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
                              } finally {
                                if (ctx.mounted) setSheet(() => saving = false);
                              }
                            },
                      child: Text(saving
                          ? AppI18n.t(lang, 'Saving...', 'កំពុងរក្សាទុក...')
                          : AppI18n.t(lang, 'Save Changes', 'រក្សាទុក')),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final user = store.user;

    final totalSpent = store.orders.fold<double>(0, (sum, o) => sum + o.total);
    final recentOrders = store.orders.take(2).toList();
    final isWide = MediaQuery.sizeOf(context).width >= 760;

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
                  maxWidth: 860,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TechTonicBrandLogo(compact: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const LanguageFlagPill(darkSurface: true),
                        if (onOpenCart != null)
                          IconButton(
                            tooltip: AppI18n.t(lang, 'Cart', 'កន្ត្រក'),
                            onPressed: onOpenCart,
                            icon: Badge(
                              isLabelVisible: store.cartCount > 0,
                              label: Text('${store.cartCount}'),
                              backgroundColor: AppColors.discountRed,
                              child: const Icon(
                                Icons.shopping_cart_outlined,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: user != null
                              ? AppI18n.t(lang, 'Edit Profile', 'កែប្រែ')
                              : AppI18n.t(lang, 'Settings', 'ការកំណត់'),
                          onPressed: () {
                            if (user != null) {
                              _openEditProfile(context, store);
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const AboutScreen()),
                              );
                            }
                          },
                          icon: Icon(
                            user != null ? Icons.edit_outlined : Icons.settings_outlined,
                            color: Colors.white,
                          ),
                        ),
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
                  // Royal Navy Profile Hero Banner
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: AppColors.royalHeaderGradient,
                    ),
                    child: Column(
                      children: [
                        AppResponsive.constrainedBody(
                          maxWidth: 860,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
                            child: Column(
                              children: [

                            // Centered Avatar + Identity / Guest Welcome
                            if (user == null) ...[
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2.5),
                                ),
                                child: const Icon(Icons.person_outline_rounded, color: Colors.white, size: 34),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                AppI18n.t(lang, 'Sign in to TechTonic', 'ចូលគណនី TechTonic'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppI18n.t(
                                  lang,
                                  'Manage orders, addresses, 2FA & KHQR checkout.',
                                  'គ្រប់គ្រងការកុម្ម៉ង់ អាសយដ្ឋាន និងការទូទាត់ KHQR។',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                              ),
                              const SizedBox(height: 16),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 360),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(builder: (_) => const AuthScreen()),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF2563EB),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                        child: Text(AppI18n.t(lang, 'Sign In', 'ចូលគណនី')),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => const AuthScreen(initialSignUp: true),
                                            ),
                                          );
                                        },
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          foregroundColor: Colors.white,
                                          side: const BorderSide(color: Colors.white70, width: 1.4),
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                        child: Text(AppI18n.t(lang, 'Register', 'ចុះឈ្មោះ')),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: CircleAvatar(
                                  radius: 34,
                                  backgroundColor: AppColors.slate800,
                                  child: ClipOval(
                                    child: SizedBox(
                                      width: 68,
                                      height: 68,
                                      child: SmartImage(
                                        source: user.avatar.isNotEmpty
                                            ? user.avatar
                                            : 'assets/images/sara.png',
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.gold,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.star_rounded, size: 15, color: AppColors.slate950),
                                    const SizedBox(width: 4),
                                    Text(
                                      AppI18n.t(lang, 'TechTonic Member', 'សមាជិក TechTonic'),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.slate950,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Curved White Transition Cap
                    Container(
                      height: 22,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                    ),
                  ],
                ),
              ),

            // Curved White Content Body
            Container(
              color: AppColors.background,
              padding: EdgeInsets.fromLTRB(isWide ? 20 : 16, 0, isWide ? 20 : 16, 36),
              child: AppResponsive.constrainedBody(
                maxWidth: 860,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (user != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: AppI18n.t(lang, 'Orders', 'ការកុម្ម៉ង់'),
                              value: '${store.orders.length}',
                              icon: Icons.inventory_2_outlined,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _MetricTile(
                              label: AppI18n.t(lang, 'Spent', 'ចំណាយសរុប'),
                              value: AppFormatters.formatUsd(totalSpent > 0 ? totalSpent : user.totalSpent),
                              icon: Icons.payments_outlined,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _MetricTile(
                              label: AppI18n.t(lang, 'Warranty', 'ការធានា'),
                              value: AppI18n.t(lang, 'Active', 'សកម្ម'),
                              icon: Icons.verified_user_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (recentOrders.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: AppColors.softCardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppI18n.t(lang, 'Recent Orders', 'ការកុម្ម៉ង់ថ្មីៗ'),
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                                  ),
                                ),
                                if (user != null)
                                  TextButton(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()),
                                    ),
                                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                    child: Text(AppI18n.t(lang, 'View All', 'មើលទាំងអស់')),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ...recentOrders.map((order) {
                              return InkWell(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => OrderTrackingScreen(initialOrder: order),
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    children: [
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
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${order.items.length} ${AppI18n.t(lang, 'items', 'មុខទំនិញ')} · ${AppFormatters.formatUsd(order.total)}',
                                              style: const TextStyle(fontSize: 11.5, color: AppColors.slate600),
                                            ),
                                          ],
                                        ),
                                      ),
                                      OrderStatusBadge(status: order.status, language: lang),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.slate400),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Account Menu List (Royal Blue icons + soft pill counters)
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: AppColors.softCardShadow,
                      ),
                      child: Column(
                        children: [
                          if (user != null) ...[
                            _MenuTile(
                              icon: Icons.receipt_long_outlined,
                              title: AppI18n.t(lang, 'My Orders & Invoices', 'ប្រវត្តិការកុម្ម៉ង់ & វិក្កយបត្រ'),
                              badgeCount: store.orders.length,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()),
                              ),
                            ),
                            const Divider(),
                            _MenuTile(
                              icon: Icons.location_on_outlined,
                              title: AppI18n.t(lang, 'Saved Delivery Addresses', 'អាសយដ្ឋានដឹកជញ្ជូន'),
                              trailingText: '${user.savedAddresses.length}',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const AddressesScreen()),
                              ),
                            ),
                            const Divider(),
                            _MenuTile(
                              icon: Icons.security_rounded,
                              title: AppI18n.t(lang, 'Password & 2FA Security', 'ពាក្យសម្ងាត់ & 2FA'),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const Security2faScreen()),
                              ),
                            ),
                            const Divider(),
                          ],
                          _MenuTile(
                            icon: Icons.local_shipping_outlined,
                            title: AppI18n.t(lang, 'Track Order', 'តាមដានការកុម្ម៉ង់'),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const OrderTrackingScreen()),
                            ),
                          ),
                          const Divider(),
                          _MenuTile(
                            icon: Icons.favorite_border_rounded,
                            title: AppI18n.t(lang, 'Saved Items', 'បញ្ជីប្រាថ្នា'),
                            badgeCount: store.wishlist.length,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const WishlistScreen()),
                            ),
                          ),
                          const Divider(),
                          _MenuTile(
                            icon: Icons.support_agent_rounded,
                            title: AppI18n.t(lang, 'Help & Support', 'មជ្ឈមណ្ឌលជំនួយ'),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const SupportScreen()),
                            ),
                          ),
                          const Divider(),
                          _MenuTile(
                            icon: Icons.translate_rounded,
                            title: AppI18n.t(lang, 'Language', 'ភាសា'),
                            trailingText: store.isKhmer ? 'ភាសាខ្មែរ' : 'English',
                            onTap: () => store.setLanguage(store.isKhmer ? 'en' : 'km'),
                          ),
                          const Divider(),
                          _MenuTile(
                            icon: Icons.info_outline_rounded,
                            title: AppI18n.t(lang, 'About TechTonic', 'អំពីហាង TechTonic'),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AboutScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (user != null) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
                        ),
                        onPressed: () async {
                          await store.logout();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppI18n.t(lang, 'Signed out successfully.', 'បានចាកចេញដោយជោគជ័យ។'),
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                        label: Text(
                          AppI18n.t(lang, 'Sign Out', 'ចាកចេញ'),
                          style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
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

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricTile({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final int? badgeCount;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    this.trailingText,
    this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primary, size: 21),
      title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeCount != null && badgeCount! > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.discountRed,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
              ),
            )
          else if (trailingText != null)
            Text(
              trailingText!,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate500),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.slate400),
        ],
      ),
    );
  }
}
