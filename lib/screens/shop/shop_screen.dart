import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_header.dart';
import '../../widgets/language_flag_pill.dart';
import '../../widgets/notifications_sheet.dart';
import '../../widgets/product_card.dart';
import '../product/product_detail_screen.dart';

class ShopScreen extends StatefulWidget {
  final String? initialCategoryId;
  final int searchFocusNonce;
  final int filterSheetNonce;

  const ShopScreen({
    super.key,
    this.initialCategoryId,
    this.searchFocusNonce = 0,
    this.filterSheetNonce = 0,
  });

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _selectedCategory = 'all';
  String _selectedSubcategory = 'all';
  String _sortBy = 'featured';
  double _maxPrice = 350;
  bool _inStockOnly = false;
  bool _wishlistOnly = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCategoryId != null && widget.initialCategoryId!.isNotEmpty) {
      _selectedCategory = widget.initialCategoryId!;
    }
  }

  @override
  void didUpdateWidget(covariant ShopScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId) {
      setState(() {
        _selectedCategory = widget.initialCategoryId?.isNotEmpty == true
            ? widget.initialCategoryId!
            : 'all';
        _selectedSubcategory = 'all';
      });
    }
    if (widget.searchFocusNonce != oldWidget.searchFocusNonce) {
      Future.microtask(() {
        if (mounted) _searchFocus.requestFocus();
      });
    }
    if (widget.filterSheetNonce != oldWidget.filterSheetNonce) {
      Future.microtask(() {
        if (mounted) {
          _openFilterSheet(context.read<StoreState>().language);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchFocus.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _activeFilterCount {
    var count = 0;
    if (_sortBy != 'featured') count++;
    if (_maxPrice < 350) count++;
    if (_inStockOnly) count++;
    if (_wishlistOnly) count++;
    return count;
  }

  void _resetAll() {
    _searchCtrl.clear();
    setState(() {
      _selectedCategory = 'all';
      _selectedSubcategory = 'all';
      _sortBy = 'featured';
      _maxPrice = 350;
      _inStockOnly = false;
      _wishlistOnly = false;
    });
  }

  List<Subcategory> _activeSubcategories(List<CategoryModel> categories) {
    if (_selectedCategory != 'all') {
      final found = categories.where(
        (c) =>
            c.id.toLowerCase() == _selectedCategory.toLowerCase() ||
            c.slug.toLowerCase() == _selectedCategory.toLowerCase(),
      );
      if (found.isNotEmpty) return found.first.subcategories;
    }
    return categories.expand((c) => c.subcategories).take(12).toList();
  }

  List<ProductModel> _filterProducts(StoreState store) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = store.products.where((p) {
      if (_wishlistOnly && !store.isInWishlist(p.id)) return false;

      if (_selectedCategory != 'all') {
        final target = _selectedCategory.toLowerCase();
        final matchCat = p.categoryId.toLowerCase() == target ||
            p.category.toLowerCase() == target ||
            p.categoryName.toLowerCase() == target;
        if (!matchCat) return false;
      }

      if (_selectedSubcategory != 'all') {
        final targetSub = _selectedSubcategory.toLowerCase();
        final subSlug = (p.subcategorySlug ?? '').toLowerCase();
        final subName = (p.subcategory ?? '').toLowerCase();
        if (subSlug != targetSub && subName != targetSub && !subName.contains(targetSub)) {
          return false;
        }
      }

      if (query.isNotEmpty) {
        final haystack = [
          p.name,
          p.tagline,
          p.description,
          p.category,
          p.categoryName,
          p.subcategory ?? '',
          p.badge ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      if (_maxPrice < 350 && p.price > _maxPrice) return false;
      if (_inStockOnly && p.stock <= 0) return false;

      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'price-asc':
          return a.price.compareTo(b.price);
        case 'price-desc':
          return b.price.compareTo(a.price);
        case 'rating':
          return b.rating.compareTo(a.rating);
        case 'newest':
          return b.sortOrder.compareTo(a.sortOrder);
        case 'featured':
        default:
          final featDiff = (b.isFeatured ? 1 : 0) - (a.isFeatured ? 1 : 0);
          if (featDiff != 0) return featDiff;
          return a.sortOrder.compareTo(b.sortOrder);
      }
    });

    return filtered;
  }

  void _openFilterSheet(String lang) {
    var tempMax = _maxPrice;
    var tempInStock = _inStockOnly;
    var tempWishlist = _wishlistOnly;
    var tempSort = _sortBy;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppI18n.t(lang, 'Filter & Sort', 'តម្រៀប & ច្រោះ'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempMax = 350;
                            tempInStock = false;
                            tempWishlist = false;
                            tempSort = 'featured';
                          });
                        },
                        child: Text(AppI18n.t(lang, 'Reset', 'កំណត់ឡើងវិញ')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppI18n.t(lang, 'Sort By', 'តម្រៀបតាម'),
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ('featured', AppI18n.t(lang, 'Featured', 'លេចធ្លោ')),
                      ('price-asc', AppI18n.t(lang, 'Price: Low-High', 'តម្លៃទាប→ខ្ពស់')),
                      ('price-desc', AppI18n.t(lang, 'Price: High-Low', 'តម្លៃខ្ពស់→ទាប')),
                      ('rating', AppI18n.t(lang, 'Top Rated', 'វាយតម្លៃខ្ពស់')),
                      ('newest', AppI18n.t(lang, 'Newest', 'ថ្មីបំផុត')),
                    ].map((opt) {
                      final selected = tempSort == opt.$1;
                      return ChoiceChip(
                        label: Text(opt.$2),
                        selected: selected,
                        onSelected: (_) => setSheetState(() => tempSort = opt.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppI18n.t(lang, 'Max Price', 'តម្លៃអតិបរមា'),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        tempMax >= 350 ? '\$350+' : AppFormatters.formatUsd(tempMax),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: tempMax,
                    min: 20,
                    max: 350,
                    divisions: 33,
                    onChanged: (v) => setSheetState(() => tempMax = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(AppI18n.t(lang, 'In Stock Only', 'មានក្នុងស្តុកតែប៉ុណ្ណោះ')),
                    value: tempInStock,
                    onChanged: (v) => setSheetState(() => tempInStock = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(AppI18n.t(lang, 'Saved Wishlist Only', 'ផលិតផលពេញចិត្តប៉ុណ្ណោះ')),
                    value: tempWishlist,
                    onChanged: (v) => setSheetState(() => tempWishlist = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _maxPrice = tempMax;
                          _inStockOnly = tempInStock;
                          _wishlistOnly = tempWishlist;
                          _sortBy = tempSort;
                        });
                        Navigator.of(ctx).pop();
                      },
                      child: Text(AppI18n.t(lang, 'Apply Filters', 'អនុវត្ត')),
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
    final categories = store.categories;
    final subcategories = _activeSubcategories(categories);
    final results = _filterProducts(store);
    final filterCount = _activeFilterCount;
    final hasAnyFilter = filterCount > 0 ||
        _selectedCategory != 'all' ||
        _selectedSubcategory != 'all' ||
        _searchCtrl.text.trim().isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.royalDeep,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.royalHeaderGradient,
          ),
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top Royal Header + White Pill Search + Filter Dropdown Pills
                AppResponsive.constrainedBody(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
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
                            IconButton(
                              tooltip: AppI18n.t(lang, 'Notifications', 'ការជូនដំណឹង'),
                              onPressed: () => NotificationsSheet.show(context),
                              icon: Badge(
                                isLabelVisible:
                                    store.orders.isNotEmpty || store.activePromos.isNotEmpty,
                                label: Text(
                                  '${store.orders.length + store.activePromos.length}',
                                ),
                                backgroundColor: AppColors.discountRed,
                                child: const Icon(
                                  Icons.notifications_none_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Pure White Pill Search Bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: AppColors.softCardShadow,
                          ),
                          child: TextField(
                            controller: _searchCtrl,
                            focusNode: _searchFocus,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.transparent,
                              hintText: AppI18n.t(
                                lang,
                                'Search products...',
                                'ស្វែងរកផលិតផល...',
                              ),
                              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.slate500),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              suffixIcon: _searchCtrl.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() {});
                                      },
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),

                      // Horizontal Dropdown Filter Pills inside Royal Header
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            _RoyalFilterPill(
                              label: _selectedCategory == 'all'
                                  ? AppI18n.t(lang, 'All', 'ទាំងអស់')
                                  : AppI18n.translateCategory(_selectedCategory, lang),
                              active: _selectedCategory == 'all' && filterCount == 0,
                              onTap: _resetAll,
                            ),
                            const SizedBox(width: 8),
                            _RoyalFilterPill(
                              label: _maxPrice < 350
                                  ? '< ${AppFormatters.formatUsd(_maxPrice)}'
                                  : AppI18n.t(lang, 'Price', 'តម្លៃ'),
                              active: _maxPrice < 350,
                              onTap: () => _openFilterSheet(lang),
                            ),
                            const SizedBox(width: 8),
                            _RoyalFilterPill(
                              label: AppI18n.t(lang, 'In Stock', 'មានស្តុក'),
                              active: _inStockOnly,
                              showChevron: false,
                              onTap: () => setState(() => _inStockOnly = !_inStockOnly),
                            ),
                            const SizedBox(width: 8),
                            _RoyalFilterPill(
                              label: AppI18n.t(lang, 'Sort', 'តម្រៀប'),
                              active: _sortBy != 'featured',
                              onTap: () => _openFilterSheet(lang),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),

                // Curved White/Background Product Sheet
                Expanded(
                  child: Material(
                    color: AppColors.background,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    clipBehavior: Clip.antiAlias,
                    child: AppResponsive.constrainedBody(
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                            child: SizedBox(
                              height: 36,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(AppI18n.t(lang, 'All Hardware', 'ទាំងអស់')),
                                      selected: _selectedCategory == 'all',
                                      onSelected: (_) {
                                        setState(() {
                                          _selectedCategory = 'all';
                                          _selectedSubcategory = 'all';
                                        });
                                      },
                                    ),
                                  ),
                                  ...categories.map(
                                    (cat) => Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(AppI18n.translateCategory(cat.name, lang)),
                                        selected: _selectedCategory.toLowerCase() == cat.id.toLowerCase(),
                                        onSelected: (_) {
                                          setState(() {
                                            _selectedCategory = cat.id;
                                            _selectedSubcategory = 'all';
                                          });
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (subcategories.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                              child: SizedBox(
                                height: 32,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: subcategories.map((sub) {
                                    final active = _selectedSubcategory == sub.slug ||
                                        _selectedSubcategory == sub.name;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: FilterChip(
                                        label: Text(sub.name, style: const TextStyle(fontSize: 11)),
                                        selected: active,
                                        onSelected: (sel) {
                                          setState(() {
                                            _selectedSubcategory = sel ? sub.slug : 'all';
                                          });
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),

                          // Result Count & Clear All Row
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${results.length} ${AppI18n.t(lang, 'products', 'ផលិតផល')}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.slate600,
                                  ),
                                ),
                                if (hasAnyFilter)
                                  TextButton(
                                    onPressed: _resetAll,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      AppI18n.t(lang, 'Clear All', 'សម្អាត'),
                                      style: const TextStyle(fontSize: 12, color: AppColors.danger),
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          // Responsive Product Grid
                          Expanded(
                            child: RefreshIndicator(
                              onRefresh: store.refreshCatalog,
                              child: store.catalogLoading && store.products.isEmpty
                                  ? const Center(child: CircularProgressIndicator())
                                  : results.isEmpty
                                      ? ListView(
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.all(48),
                                              child: Column(
                                                children: [
                                                  const Icon(Icons.search_off_rounded,
                                                      size: 48, color: AppColors.slate400),
                                                  const SizedBox(height: 12),
                                                  Text(
                                                    AppI18n.t(
                                                      lang,
                                                      'No matching products',
                                                      'រកមិនឃើញផលិតផលទេ',
                                                    ),
                                                    style: const TextStyle(
                                                        fontWeight: FontWeight.w800, fontSize: 16),
                                                  ),
                                                  const SizedBox(height: 10),
                                                  OutlinedButton(
                                                    onPressed: _resetAll,
                                                    child: Text(
                                                        AppI18n.t(lang, 'Reset Filters', 'សម្អាតតម្រង')),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        )
                                      : LayoutBuilder(
                                          builder: (context, constraints) {
                                            final cols =
                                                AppResponsive.productColumns(constraints.maxWidth);
                                            final extent = AppResponsive.productCardExtent(context);
                                            return GridView.builder(
                                              padding: const EdgeInsets.all(16),
                                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: cols,
                                                mainAxisSpacing: 12,
                                                crossAxisSpacing: 12,
                                                mainAxisExtent: extent,
                                              ),
                                              itemCount: results.length,
                                              itemBuilder: (context, idx) {
                                                final product = results[idx];
                                                return ProductCard(
                                                  product: product,
                                                  onTap: () {
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder: (_) => ProductDetailScreen(
                                                          productId: product.id,
                                                          initialProduct: product,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            );
                                          },
                                        ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoyalFilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final bool showChevron;
  final VoidCallback onTap;

  const _RoyalFilterPill({
    required this.label,
    required this.active,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2563EB) : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: active ? Colors.white.withValues(alpha: 0.35) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.slate900,
              ),
            ),
            if (showChevron) ...[
              const SizedBox(width: 3),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: active ? Colors.white : AppColors.slate700,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
