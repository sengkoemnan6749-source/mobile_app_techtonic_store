import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/i18n.dart';
import '../state/app_state.dart';
import 'account/account_screen.dart';
import 'cart/cart_screen.dart';
import 'home/home_screen.dart';
import 'shop/shop_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  String? _shopCategoryId;
  int _searchFocusNonce = 0;
  int _filterSheetNonce = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = context.read<StoreState>();
      if (!store.initialized) {
        unawaited(store.init());
      }
    });
  }

  void _openShop({
    String? categoryId,
    bool focusSearch = false,
    bool openFilter = false,
  }) {
    setState(() {
      _shopCategoryId = categoryId;
      if (focusSearch) _searchFocusNonce++;
      if (openFilter) _filterSheetNonce++;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final cartCount = store.cartCount;
    final useRail = MediaQuery.sizeOf(context).width >= 960;

    final pages = IndexedStack(
      index: _tabIndex,
      children: [
        HomeScreen(
          onExploreShop: (catId) => _openShop(categoryId: catId),
          onOpenSearch: () => _openShop(categoryId: null, focusSearch: true),
          onOpenFilter: () => _openShop(categoryId: null, openFilter: true),
          onOpenCart: () => setState(() => _tabIndex = 2),
        ),
        ShopScreen(
          initialCategoryId: _shopCategoryId,
          searchFocusNonce: _searchFocusNonce,
          filterSheetNonce: _filterSheetNonce,
        ),
        CartScreen(onExploreShop: () => _openShop(categoryId: null)),
        AccountScreen(onOpenCart: () => setState(() => _tabIndex = 2)),
      ],
    );

    return Scaffold(
      body: useRail
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _tabIndex = idx),
                  backgroundColor: AppColors.surface,
                  indicatorColor: AppColors.primarySoft,
                  labelType: NavigationRailLabelType.all,
                  selectedLabelTextStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                  unselectedLabelTextStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate500,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                  ),
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(
                        Icons.home_outlined,
                        color: AppColors.slate500,
                      ),
                      selectedIcon: const Icon(
                        Icons.home_rounded,
                        color: AppColors.primary,
                      ),
                      label: Text(AppI18n.t(lang, 'Home', 'ទំព័រដើម')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(
                        Icons.grid_view_outlined,
                        color: AppColors.slate500,
                      ),
                      selectedIcon: const Icon(
                        Icons.grid_view_rounded,
                        color: AppColors.primary,
                      ),
                      label: Text(AppI18n.t(lang, 'Shop', 'ហាង')),
                    ),
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: cartCount > 0,
                        backgroundColor: AppColors.discountRed,
                        label: Text('$cartCount'),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          color: AppColors.slate500,
                        ),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: cartCount > 0,
                        backgroundColor: AppColors.discountRed,
                        label: Text('$cartCount'),
                        child: const Icon(
                          Icons.shopping_bag_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      label: Text(AppI18n.t(lang, 'Cart', 'កន្ត្រក')),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.slate500,
                      ),
                      selectedIcon: const Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                      ),
                      label: Text(AppI18n.t(lang, 'Account', 'គណនី')),
                    ),
                  ],
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.border,
                ),
                Expanded(child: pages),
              ],
            )
          : pages,
      bottomNavigationBar: useRail
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 14,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  backgroundColor: AppColors.surface,
                  indicatorColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  height: 64,
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppColors.primary : AppColors.slate500,
                    );
                  }),
                  iconTheme: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return IconThemeData(
                      color: selected ? AppColors.primary : AppColors.slate500,
                      size: 23,
                    );
                  }),
                ),
                child: NavigationBar(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _tabIndex = idx),
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home_rounded),
                      label: AppI18n.t(lang, 'Home', 'ទំព័រដើម'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.grid_view_outlined),
                      selectedIcon: const Icon(Icons.grid_view_rounded),
                      label: AppI18n.t(lang, 'Shop', 'ហាង'),
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: cartCount > 0,
                        backgroundColor: AppColors.discountRed,
                        label: Text('$cartCount'),
                        child: const Icon(Icons.shopping_bag_outlined),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: cartCount > 0,
                        backgroundColor: AppColors.discountRed,
                        label: Text('$cartCount'),
                        child: const Icon(Icons.shopping_bag_rounded),
                      ),
                      label: AppI18n.t(lang, 'Cart', 'កន្ត្រក'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.person_outline_rounded),
                      selectedIcon: const Icon(Icons.person_rounded),
                      label: AppI18n.t(lang, 'Account', 'គណនី'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
