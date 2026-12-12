import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/i18n.dart';
import '../state/app_state.dart';
import 'language_flag_pill.dart';
import 'notifications_sheet.dart';

/// Original TechTonic crest + orange script logo + neon-lime STORE pill
/// matching `F:\E-Commerce\frontend\src\components\layout\Navbar.jsx`.
class TechTonicBrandLogo extends StatelessWidget {
  final bool compact;

  const TechTonicBrandLogo({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/techtonic-crest.png',
            width: compact ? 26 : 30,
            height: compact ? 26 : 30,
            fit: BoxFit.contain,
          ),
          SizedBox(width: compact ? 6 : 7),
          Image.asset(
            'assets/images/techtonic-script-orange.png',
            height: compact ? 17 : 20,
            fit: BoxFit.contain,
          ),
          SizedBox(width: compact ? 5 : 6),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 5 : 6,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFCAFC05),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              'STORE',
              style: TextStyle(
                color: AppColors.slate950,
                fontSize: compact ? 8.5 : 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  final List<Widget>? actions;
  final bool showBack;
  final bool darkRoyal;
  final VoidCallback? onSearchTap;
  final VoidCallback? onCartTap;

  const BrandAppBar({
    super.key,
    this.actions,
    this.showBack = false,
    this.darkRoyal = false,
    this.onSearchTap,
    this.onCartTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final cartCount = store.cartCount;
    final notificationCount = store.activePromos.length + store.orders.length;
    final showInlineSearch = onSearchTap != null && MediaQuery.sizeOf(context).width >= 760;

    final fgColor = darkRoyal ? Colors.white : AppColors.slate950;

    return AppBar(
      backgroundColor: darkRoyal ? Colors.transparent : AppColors.surface,
      foregroundColor: fgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 58,
      automaticallyImplyLeading: showBack,
      leading: null,
      titleSpacing: showBack ? 0 : 16,
      title: Row(
        children: [
          Flexible(
            flex: showInlineSearch ? 0 : 1,
            child: const TechTonicBrandLogo(),
          ),
          if (showInlineSearch) ...[
            const SizedBox(width: 24),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: InkWell(
                  onTap: onSearchTap,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: darkRoyal ? Colors.transparent : AppColors.border,
                      ),
                      boxShadow: AppColors.softCardShadow,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, size: 18, color: AppColors.slate500),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppI18n.t(
                              lang,
                              'Search for products...',
                              'ស្វែងរកផលិតផល...',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.slate400,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        LanguageFlagPill(darkSurface: darkRoyal),
        IconButton(
          tooltip: AppI18n.t(lang, 'Notifications', 'ការជូនដំណឹង'),
          onPressed: () => NotificationsSheet.show(context),
          icon: Badge(
            isLabelVisible: notificationCount > 0,
            label: Text('$notificationCount'),
            backgroundColor: AppColors.discountRed,
            child: Icon(Icons.notifications_none_rounded, color: fgColor, size: 23),
          ),
        ),
        if (onCartTap != null)
          IconButton(
            tooltip: AppI18n.t(lang, 'Cart', 'កន្ត្រក'),
            onPressed: onCartTap,
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              backgroundColor: AppColors.discountRed,
              child: Icon(Icons.shopping_cart_outlined, color: fgColor, size: 22),
            ),
          ),
        if (actions != null)
          IconTheme(
            data: IconThemeData(color: fgColor),
            child: Row(mainAxisSize: MainAxisSize.min, children: actions!),
          ),
        const SizedBox(width: 6),
      ],
    );
  }
}
