import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../models/promo.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_header.dart';
import '../../widgets/language_flag_pill.dart';
import '../../widgets/notifications_sheet.dart';
import '../../widgets/product_card.dart';
import '../../widgets/smart_image.dart';
import '../product/product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final void Function(String? categoryId) onExploreShop;
  final VoidCallback? onOpenSearch;
  final VoidCallback? onOpenFilter;
  final VoidCallback? onOpenCart;

  const HomeScreen({
    super.key,
    required this.onExploreShop,
    this.onOpenSearch,
    this.onOpenFilter,
    this.onOpenCart,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _bannerCtrl = PageController();
  Timer? _bannerTimer;
  int _bannerPage = 0;
  int _bannerSlideCount = 1;

  @override
  void initState() {
    super.initState();
    _startBannerTimer();
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_bannerCtrl.hasClients || _bannerSlideCount <= 1) return;
      final nextPage = (_bannerPage + 1) % _bannerSlideCount;
      _bannerCtrl.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final categories = store.categories;
    final allProducts = store.products;
    final cartCount = store.cartCount;
    final notificationCount = store.activePromos.length + store.orders.length;

    final discounted = allProducts.where((p) => p.discountPercent > 0).toList();
    final featuredPool = allProducts.where((p) => p.isFeatured).toList();
    final trending = (featuredPool.isNotEmpty
            ? featuredPool
            : discounted.isNotEmpty
                ? discounted
                : allProducts)
        .take(6)
        .toList();
    final trendingIds = trending.map((p) => p.id).toSet();

    final remainingPool = [
      ...discounted.where((p) => !trendingIds.contains(p.id)),
      ...allProducts.where((p) => !trendingIds.contains(p.id)),
      ...allProducts,
    ];
    final featuredMore = <ProductModel>[];
    final seen = <String>{};
    for (final p in remainingPool) {
      if (seen.add(p.id)) {
        featuredMore.add(p);
        if (featuredMore.length >= 6) break;
      }
    }

    final primaryPromo = store.activePromos.isNotEmpty ? store.activePromos.first : null;
    final bannerSlides = _buildSlides(lang, primaryPromo, allProducts);
    _bannerSlideCount = bannerSlides.length;
    if (_bannerPage >= _bannerSlideCount && _bannerSlideCount > 0) {
      _bannerPage = 0;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surface,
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
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TechTonicBrandLogo(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const LanguageFlagPill(darkSurface: true),
                        IconButton(
                          tooltip: AppI18n.t(lang, 'Notifications', 'ការជូនដំណឹង'),
                          onPressed: () => NotificationsSheet.show(context),
                          icon: Badge(
                            isLabelVisible: notificationCount > 0,
                            label: Text('$notificationCount'),
                            backgroundColor: AppColors.discountRed,
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 23,
                            ),
                          ),
                        ),
                        if (widget.onOpenCart != null)
                          IconButton(
                            tooltip: AppI18n.t(lang, 'Cart', 'កន្ត្រក'),
                            onPressed: widget.onOpenCart,
                            icon: Badge(
                              isLabelVisible: cartCount > 0,
                              label: Text('$cartCount'),
                              backgroundColor: AppColors.discountRed,
                              child: const Icon(
                                Icons.shopping_cart_outlined,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Scrollable Feed Under Pinned Navbar
            Expanded(
              child: RefreshIndicator(
                onRefresh: store.refreshCatalog,
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // Royal Blue Hero Block + Overlapping Curved Sheet Edge
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: AppColors.royalHeaderGradient,
                      ),
                      child: Column(
                        children: [
                          AppResponsive.constrainedBody(
                            child: Column(
                              children: [
                                // Crisp White Pill Search Bar inside Royal Blue Header
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(28),
                                  boxShadow: AppColors.softCardShadow,
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: widget.onOpenSearch ?? () => widget.onExploreShop(null),
                                    borderRadius: BorderRadius.circular(28),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.search_rounded,
                                            size: 20,
                                            color: AppColors.slate500,
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Text(
                                              AppI18n.t(
                                                lang,
                                                'Search on TechTonic...',
                                                'ស្វែងរកលើ TechTonic...',
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.slate400,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: widget.onOpenFilter ?? () => widget.onExploreShop(null),
                                            borderRadius: BorderRadius.circular(16),
                                            child: const Padding(
                                              padding: EdgeInsets.all(6),
                                              child: Icon(
                                                Icons.tune_rounded,
                                                size: 19,
                                                color: AppColors.slate600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // 3. Royal Blue Spotlight Hero Banner Carousel
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = constraints.maxWidth >= 560;
                                  return Container(
                                    height: wide ? 208 : 184,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x2E040C24),
                                          blurRadius: 18,
                                          offset: Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Stack(
                                        children: [
                                          const Positioned.fill(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    Color(0xFF0A1D56),
                                                    Color(0xFF1D4ED8),
                                                    Color(0xFF0F2B7A),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned.fill(
                                            child: Image.asset(
                                              'assets/images/hero_banner_bg.png',
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          Positioned.fill(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.centerLeft,
                                                  end: Alignment.centerRight,
                                                  colors: [
                                                    const Color(0x9E06133B),
                                                    const Color(0x360E2A7A),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          PageView.builder(
                                            controller: _bannerCtrl,
                                            itemCount: bannerSlides.length,
                                            onPageChanged: (idx) {
                                              setState(() => _bannerPage = idx);
                                              _startBannerTimer();
                                            },
                                            itemBuilder: (_, idx) {
                                              final slide = bannerSlides[idx];
                                              final hasSlideImage =
                                                  slide.image != null && slide.image!.isNotEmpty;
                                              return Padding(
                                                padding: EdgeInsets.fromLTRB(
                                                  wide ? 24 : 18,
                                                  16,
                                                  wide ? 22 : 16,
                                                  26,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      flex: wide ? 6 : 6,
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        children: [
                                                          Text(
                                                            slide.eyebrow,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: const TextStyle(
                                                              fontSize: 12,
                                                              fontWeight: FontWeight.w700,
                                                              color: Color(0xFFBFDBFE),
                                                            ),
                                                          ),
                                                          const SizedBox(height: 2),
                                                          Text(
                                                            slide.headline,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              fontSize: wide ? 28 : 22,
                                                              fontWeight: FontWeight.w900,
                                                              color: Colors.white,
                                                              letterSpacing: -0.5,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 2),
                                                          Text(
                                                            slide.subtitle,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: const TextStyle(
                                                              fontSize: 11.5,
                                                              fontWeight: FontWeight.w500,
                                                              color: Colors.white70,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 11),
                                                          ElevatedButton(
                                                            onPressed: slide.onAction,
                                                            style: ElevatedButton.styleFrom(
                                                              backgroundColor: AppColors.gold,
                                                              foregroundColor: AppColors.slate950,
                                                              padding: EdgeInsets.symmetric(
                                                                horizontal: wide ? 18 : 14,
                                                                vertical: 8,
                                                              ),
                                                              minimumSize: Size.zero,
                                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                              shape: RoundedRectangleBorder(
                                                                borderRadius: BorderRadius.circular(24),
                                                              ),
                                                            ),
                                                            child: Row(
                                                              mainAxisSize: MainAxisSize.min,
                                                              children: [
                                                                Flexible(
                                                                  child: Text(
                                                                    slide.cta,
                                                                    maxLines: 1,
                                                                    overflow: TextOverflow.ellipsis,
                                                                    style: const TextStyle(
                                                                      fontSize: 12,
                                                                      fontWeight: FontWeight.w800,
                                                                    ),
                                                                  ),
                                                                ),
                                                                const SizedBox(width: 4),
                                                                const Icon(Icons.arrow_forward_rounded, size: 14),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      flex: wide ? 4 : 5,
                                                      child: Center(
                                                        child: hasSlideImage
                                                            ? ConstrainedBox(
                                                                constraints: BoxConstraints(
                                                                  maxHeight: wide ? 148 : 122,
                                                                  maxWidth: wide ? 186 : 144,
                                                                ),
                                                                child: SmartImage(
                                                                  source: slide.image!,
                                                                  fit: BoxFit.contain,
                                                                ),
                                                              )
                                                            : ConstrainedBox(
                                                                constraints: BoxConstraints(
                                                                  maxHeight: wide ? 148 : 122,
                                                                ),
                                                                child: Image.asset(
                                                                  'assets/images/techtonic-hero-banner-blended.png',
                                                                  fit: BoxFit.contain,
                                                                  errorBuilder: (_, _, _) =>
                                                                      const SizedBox.shrink(),
                                                                ),
                                                              ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                          if (bannerSlides.length > 1)
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              bottom: 9,
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: List.generate(bannerSlides.length, (idx) {
                                                  final active = idx == _bannerPage;
                                                  return AnimatedContainer(
                                                    duration: const Duration(milliseconds: 220),
                                                    width: active ? 16 : 6,
                                                    height: 6,
                                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                                    decoration: BoxDecoration(
                                                      color: active
                                                          ? AppColors.gold
                                                          : Colors.white.withValues(alpha: 0.45),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                  );
                                                }),
                                              ),
                                            ),
                                          Positioned.fill(
                                            child: IgnorePointer(
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: Colors.white.withValues(alpha: 0.16),
                                                    width: 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Curved top edge transitioning smoothly into the white sheet
                      Container(
                        height: 20,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                        ),
                      ),
                    ],
                  ),
                ),

              // 4. White Content Body
              ColoredBox(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: AppResponsive.constrainedBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!store.apiOnline && store.catalogError != null)
                        Container(
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.warning),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  AppI18n.t(
                                    lang,
                                    'Unable to reach store API. Pull down to retry.',
                                    'មិនអាចភ្ជាប់ទៅ API បានទេ។ អូសចុះក្រោមដើម្បីសាកល្បងម្តងទៀត។',
                                  ),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                              TextButton(
                                onPressed: store.refreshCatalog,
                                child: Text(AppI18n.t(lang, 'Retry', 'សាកល្បង')),
                              ),
                            ],
                          ),
                        ),

                      // Circular Soft-Blue Category Row
                      if (store.catalogLoading && categories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (categories.length <= 4 && constraints.maxWidth >= 320) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                                child: Row(
                                  children: categories.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final cat = entry.value;
                                    return Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          right: idx == categories.length - 1 ? 0 : 8,
                                        ),
                                        child: _CircleCategoryItem(
                                          category: cat,
                                          index: idx,
                                          lang: lang,
                                          onTap: () => widget.onExploreShop(cat.id),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            }
                            return SizedBox(
                              height: 90,
                              child: ListView.separated(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                scrollDirection: Axis.horizontal,
                                itemCount: categories.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 14),
                                itemBuilder: (_, idx) => SizedBox(
                                  width: 78,
                                  child: _CircleCategoryItem(
                                    category: categories[idx],
                                    index: idx,
                                    lang: lang,
                                    onTap: () => widget.onExploreShop(categories[idx].id),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // Trending Products Grid
                      _SectionHeader(
                        title: AppI18n.t(lang, 'Trending Products', 'ផលិតផលពេញនិយម'),
                        actionLabel: AppI18n.t(lang, 'See All', 'មើលទាំងអស់'),
                        onAction: () => widget.onExploreShop(null),
                      ),
                      if (store.catalogLoading && allProducts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        _ProductGridSection(products: trending),

                      // Featured Hardware Grid
                      if (featuredMore.isNotEmpty) ...[
                        _SectionHeader(
                          title: AppI18n.t(lang, 'Featured Hardware', 'ឧបករណ៍បច្ចេកវិទ្យាពិសេស'),
                          actionLabel: AppI18n.t(lang, 'See All', 'មើលទាំងអស់'),
                          onAction: () => widget.onExploreShop(null),
                        ),
                        _ProductGridSection(products: featuredMore),
                      ],
                    ],
                  ),
                ),
                ),
              ),
            ],
          ),
        ),
        ),
        ],
      ),
    ),
  );
  }

  List<_HeroSlideData> _buildSlides(
    String lang,
    PromoCodeModel? primaryPromo,
    List<ProductModel> allProducts,
  ) {
    final slides = <_HeroSlideData>[];
    final firstHeroProduct = allProducts.isNotEmpty ? allProducts.first : null;

    if (primaryPromo != null) {
      final discountText = primaryPromo.type == 'percentage'
          ? '${primaryPromo.value.toStringAsFixed(0)}% Off'
          : '${AppFormatters.formatUsd(primaryPromo.value)} Off';
      slides.add(
        _HeroSlideData(
          eyebrow: AppI18n.t(lang, 'Big Savings', 'ប្រូម៉ូសិនពិសេស'),
          headline: '${AppI18n.t(lang, 'Up to', 'បញ្ចុះ')} $discountText',
          subtitle: AppI18n.t(
            lang,
            'Use code ${primaryPromo.code} at checkout',
            'ប្រើកូដ ${primaryPromo.code} ពេលទូទាត់',
          ),
          cta: AppI18n.t(lang, 'Shop Now', 'ទិញឥឡូវនេះ'),
          image: firstHeroProduct?.image,
          onAction: () {
            Clipboard.setData(ClipboardData(text: primaryPromo.code));
            widget.onExploreShop(null);
          },
        ),
      );
    }

    final discounted = allProducts.where((p) => p.discountPercent > 0).take(3).toList();
    for (final p in discounted) {
      slides.add(
        _HeroSlideData(
          eyebrow: AppI18n.translateCategory(p.category, lang),
          headline: '${AppI18n.t(lang, 'Save', 'សន្សំ')} ${p.discountPercent}%',
          subtitle: p.name,
          cta: AppI18n.t(lang, 'Shop Now', 'ទិញឥឡូវនេះ'),
          image: p.image,
          onAction: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProductDetailScreen(productId: p.id, initialProduct: p),
              ),
            );
          },
        ),
      );
    }

    if (slides.isEmpty) {
      slides.add(
        _HeroSlideData(
          eyebrow: AppI18n.t(lang, 'Big Savings', 'ការបញ្ចុះតម្លៃពិសេស'),
          headline: AppI18n.t(lang, 'Top Tech Deals', 'ឧបករណ៍បច្ចេកវិទ្យា'),
          subtitle: AppI18n.t(lang, 'Audio, wearables & GaN power', 'កាស នាឡិកា និងឆ្នាំងសាក GaN'),
          cta: AppI18n.t(lang, 'Shop Now', 'ទិញឥឡូវនេះ'),
          image: firstHeroProduct?.image,
          onAction: () => widget.onExploreShop(null),
        ),
      );
    }

    return slides;
  }
}

class _HeroSlideData {
  final String eyebrow;
  final String headline;
  final String subtitle;
  final String cta;
  final String? image;
  final VoidCallback onAction;

  const _HeroSlideData({
    required this.eyebrow,
    required this.headline,
    required this.subtitle,
    required this.cta,
    required this.image,
    required this.onAction,
  });
}

class _CircleCategoryItem extends StatelessWidget {
  final CategoryModel category;
  final int index;
  final String lang;
  final VoidCallback onTap;

  const _CircleCategoryItem({
    required this.category,
    required this.index,
    required this.lang,
    required this.onTap,
  });

  static const List<({Color color, IconData icon})> _styles = [
    (color: Color(0xFF1652F0), icon: Icons.headphones_rounded),
    (color: Color(0xFF2563EB), icon: Icons.watch_rounded),
    (color: Color(0xFF0EA5E9), icon: Icons.keyboard_rounded),
    (color: Color(0xFF1D4ED8), icon: Icons.bolt_rounded),
  ];

  ({Color color, IconData icon}) _resolveStyle() {
    final lower = category.id.toLowerCase();
    if (lower.contains('audio')) return _styles[0];
    if (lower.contains('wear') || lower.contains('watch')) return _styles[1];
    if (lower.contains('periph') || lower.contains('work')) return _styles[2];
    if (lower.contains('power') || lower.contains('charg')) return _styles[3];
    return _styles[index % _styles.length];
  }

  String _shortLabel(String translated) {
    final clean = translated.trim();
    if (clean.contains('&')) {
      return clean.split('&').first.trim();
    }
    return clean;
  }

  @override
  Widget build(BuildContext context) {
    final style = _resolveStyle();
    final label = _shortLabel(AppI18n.translateCategory(category.name, lang));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
              ),
              child: Icon(style.icon, color: style.color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.slate800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: AppColors.slate950,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel),
                const SizedBox(width: 3),
                const Icon(Icons.arrow_forward_rounded, size: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductGridSection extends StatelessWidget {
  final List<ProductModel> products;

  const _ProductGridSection({required this.products});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = AppResponsive.productColumns(constraints.maxWidth);
        final extent = AppResponsive.productCardExtent(context);
        return GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: extent,
          ),
          itemCount: products.length,
          itemBuilder: (context, idx) {
            final p = products[idx];
            return ProductCard(
              product: p,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProductDetailScreen(productId: p.id, initialProduct: p),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
