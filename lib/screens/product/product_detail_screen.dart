import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../models/product.dart';
import '../../state/app_state.dart';
import '../../widgets/smart_image.dart';
import '../auth/auth_screen.dart';
import '../checkout/checkout_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  final ProductModel? initialProduct;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final PageController _pageController = PageController();
  ProductModel? _product;
  List<ProductReview> _reviews = [];
  bool _loading = true;
  bool _specsTableMode = false;
  int _activeGalleryIndex = 0;
  String _selectedVariant = 'Standard';
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    if (_product != null && _product!.variants.isNotEmpty) {
      _selectedVariant = _product!.variants.first.name;
    }
    _loadDetail();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    final store = context.read<StoreState>();
    try {
      final fetched = await store.catalogService.fetchProductById(widget.productId);
      if (!mounted) return;
      if (fetched != null) {
        setState(() {
          _product = fetched;
          _reviews = fetched.reviews;
          if (fetched.variants.isNotEmpty) {
            final stillExists = fetched.variants.any((v) => v.name == _selectedVariant);
            if (!stillExists) {
              _selectedVariant = fetched.variants.first.name;
            }
          }
        });
      }
    } catch (_) {
      // Fallback to cached product
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectVariant(ProductVariant variant) {
    final gallery = _product?.gallery ?? [];
    final imgIdx = gallery.indexOf(variant.image);
    setState(() {
      _selectedVariant = variant.name;
      if (imgIdx >= 0) {
        _activeGalleryIndex = imgIdx;
        _pageController.animateToPage(
          imgIdx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _openWriteReviewSheet(StoreState store) async {
    final lang = store.language;
    if (!store.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppI18n.t(lang, 'Please sign in to write a review.', 'សូមចូលគណនីជាមុនដើម្បីសរសេរមតិយោបល់។')),
        ),
      );
      return;
    }

    final nameCtrl = TextEditingController(text: store.user?.fullName ?? '');
    final titleCtrl = TextEditingController();
    final commentCtrl = TextEditingController();
    var rating = 5;
    var submitting = false;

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
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppI18n.t(lang, 'Write a Customer Review', 'សរសេរមតិយោបល់'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(lang, 'Your Name *', 'ឈ្មោះរបស់អ្នក *'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          AppI18n.t(lang, 'Rating:', 'ការវាយតម្លៃ៖'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        ...List.generate(5, (i) {
                          final star = i + 1;
                          return IconButton(
                            onPressed: () => setSheet(() => rating = star),
                            icon: Icon(
                              star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                              color: AppColors.amber,
                            ),
                            visualDensity: VisualDensity.compact,
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(lang, 'Review Headline', 'ចំណងជើងមតិយោបល់'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: commentCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(lang, 'Your Review *', 'មតិយោបល់របស់អ្នក *'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                if (nameCtrl.text.trim().isEmpty || commentCtrl.text.trim().isEmpty) {
                                  return;
                                }
                                setSheet(() => submitting = true);
                                try {
                                  final res = await store.catalogService.addProductReview(
                                    _product!.id,
                                    author: nameCtrl.text,
                                    rating: rating,
                                    title: titleCtrl.text.isEmpty ? 'Verified Customer Review' : titleCtrl.text,
                                    comment: commentCtrl.text,
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _reviews.insert(0, res.review);
                                  });
                                  await store.refreshCatalog();
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) setSheet(() => submitting = false);
                                }
                              },
                        child: Text(
                          submitting
                              ? AppI18n.t(lang, 'Submitting...', 'កំពុងបញ្ជូន...')
                              : AppI18n.t(lang, 'Submit Review', 'បញ្ជូនមតិយោបល់'),
                        ),
                      ),
                    ),
                  ],
                ),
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
    final product = _product;

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: Text(AppI18n.t(lang, 'Product Detail', 'ព័ត៌មានផលិតផល'))),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: Text(AppI18n.t(lang, 'Product not found', 'រកមិនឃើញផលិតផល')),
              ),
      );
    }

    final gallery = product.gallery.isNotEmpty ? product.gallery : [product.image];
    final activeImage = gallery[_activeGalleryIndex.clamp(0, gallery.length - 1)];
    final wishlisted = store.isInWishlist(product.id);
    final related = store.products
        .where((p) => p.categoryId == product.categoryId && p.id != product.id)
        .take(4)
        .toList();
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 760;
    final freeShipThreshold = store.shippingConfig.freeShippingThreshold;
    final isFreeShipping = freeShipThreshold <= 0 || product.price >= freeShipThreshold;

    final bodyContent = AppResponsive.constrainedBody(
      child: ListView(
        padding: EdgeInsets.fromLTRB(isWide ? 20 : 0, isWide ? 20 : 0, isWide ? 20 : 0, 108),
        children: [
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: _buildGalleryCard(product, gallery, isWide: true),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 6,
                  child: _buildOverviewInfo(product, lang, isWide: true, isFreeShipping: isFreeShipping),
                ),
              ],
            )
          else ...[
            _buildGalleryCard(product, gallery, isWide: false),
            Transform.translate(
              offset: const Offset(0, -18),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: _buildOverviewInfo(product, lang, isWide: false, isFreeShipping: isFreeShipping),
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isWide ? 0 : 16),
            child: _buildLowerSections(store, product, lang, related, isWide: isWide),
          ),
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isWide ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: isWide
            ? AppBar(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.slate950,
                surfaceTintColor: Colors.transparent,
                title: Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate950,
                  ),
                ),
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                actions: [
                  IconButton(
                    onPressed: () => store.toggleWishlist(product),
                    icon: Icon(
                      wishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: wishlisted ? AppColors.discountRed : AppColors.slate600,
                    ),
                  ),
                ],
              )
            : null,
        body: isWide
            ? bodyContent
            : Stack(
                children: [
                  bodyContent,
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _FloatingGalleryBtn(
                            tooltip: 'Back',
                            icon: Icons.arrow_back_rounded,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          _FloatingGalleryBtn(
                            tooltip: AppI18n.t(lang, 'Wishlist', 'បញ្ជីប្រាថ្នា'),
                            icon: wishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            iconColor: wishlisted ? AppColors.discountRed : AppColors.slate900,
                            onTap: () => store.toggleWishlist(product),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.of(context).padding.bottom + 10,
            ),
            child: AppResponsive.constrainedBody(
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _quantity <= 1 || product.stock <= 0
                              ? null
                              : () => setState(() => _quantity--),
                          icon: const Icon(Icons.remove_rounded, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '$_quantity',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                        ),
                        IconButton(
                          onPressed: _quantity >= (product.stock > 0 ? product.stock : 10) ||
                                  product.stock <= 0
                              ? null
                              : () => setState(() => _quantity++),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: product.stock <= 0
                          ? null
                          : () {
                              store.addToCart(
                                product,
                                quantity: _quantity,
                                variant: _selectedVariant,
                                image: activeImage,
                              );
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppI18n.t(lang, 'Added to Cart!', 'បានបន្ថែមទៅកន្ត្រក!'),
                                    ),
                                  ),
                                );
                            },
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
                      label: Text(AppI18n.t(lang, 'Add to Cart', 'បន្ថែមទៅកន្ត្រក')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary, width: 1.4),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    ),
                    onPressed: product.stock <= 0
                        ? null
                        : () async {
                            store.addToCart(
                              product,
                              quantity: _quantity,
                              variant: _selectedVariant,
                              image: activeImage,
                            );
                            if (!store.isAuthenticated) {
                              final signedIn = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(builder: (_) => const AuthScreen()),
                              );
                              if (signedIn != true || !context.mounted) return;
                            }
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                            );
                          },
                    child: Text(AppI18n.t(lang, 'Buy Now', 'ទិញឥឡូវ')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryCard(ProductModel product, List<String> gallery, {required bool isWide}) {
    final topPad = isWide ? 18.0 : MediaQuery.paddingOf(context).top + 56.0;
    return Container(
      padding: EdgeInsets.fromLTRB(16, topPad, 16, isWide ? 16 : 30),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA), Color(0xFFE0ECFF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: isWide ? BorderRadius.circular(24) : BorderRadius.zero,
      ),
      child: Column(
        children: [
          SizedBox(
            height: isWide ? 340 : 250,
            child: PageView.builder(
              controller: _pageController,
              itemCount: gallery.length,
              onPageChanged: (idx) {
                setState(() {
                  _activeGalleryIndex = idx;
                  final matchingVariant = product.variants.where((v) => v.image == gallery[idx]);
                  if (matchingVariant.isNotEmpty) {
                    _selectedVariant = matchingVariant.first.name;
                  }
                });
              },
              itemBuilder: (_, idx) => Padding(
                padding: const EdgeInsets.all(14),
                child: SmartImage(source: gallery[idx], fit: BoxFit.contain),
              ),
            ),
          ),
          if (gallery.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(gallery.length, (idx) {
                final selected = idx == _activeGalleryIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: selected ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: gallery.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final selected = idx == _activeGalleryIndex;
                  return InkWell(
                    onTap: () {
                      _pageController.animateToPage(
                        idx,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 54,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? AppColors.primary : Colors.white,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: SmartImage(source: gallery[idx]),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOverviewInfo(
    ProductModel product,
    String lang, {
    required bool isWide,
    required bool isFreeShipping,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppI18n.translateCategory(product.category, lang).toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'SKU: ${product.sku ?? product.id.toUpperCase()}',
              style: const TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: AppColors.slate400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          product.name,
          style: TextStyle(
            fontSize: isWide ? 24 : 21,
            fontWeight: FontWeight.w900,
            height: 1.2,
            color: AppColors.slate950,
          ),
        ),
        if (product.tagline.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            product.tagline,
            style: const TextStyle(fontSize: 13.5, color: AppColors.slate500, fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: AppColors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
                const SizedBox(width: 4),
                Text(
                  '(${product.reviewsCount} ${AppI18n.t(lang, 'reviews', 'មតិយោបល់')})',
                  style: const TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: product.stock > 0 ? AppColors.successLight : AppColors.dangerLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: product.stock > 0 ? AppColors.success : AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    product.stock > 0
                        ? '${AppI18n.t(lang, 'In Stock', 'មានក្នុងស្តុក')} (${product.stock})'
                        : AppI18n.t(lang, 'Out of Stock', 'អស់ស្តុក'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: product.stock > 0 ? const Color(0xFF065F46) : AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
            if (isFreeShipping)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppI18n.t(lang, 'Free Shipping', 'ដឹកជញ្ជូនឥតគិតថ្លៃ'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    AppFormatters.formatUsd(product.price),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: AppColors.slate950,
                    ),
                  ),
                  if (product.originalPrice != null && product.originalPrice! > product.price)
                    Text(
                      AppFormatters.formatUsd(product.originalPrice),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.slate400,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  if (product.discountPercent > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.discountRed,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '-${product.discountPercent}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${AppI18n.t(lang, 'Approx.', 'ប្រហែល')} ${AppFormatters.formatKhr(product.price)} (${AppI18n.t(lang, 'VAT included', 'រួមបញ្ចូល VAT')})',
                style: const TextStyle(fontSize: 12, color: AppColors.slate500, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          product.description,
          style: const TextStyle(fontSize: 13.5, color: AppColors.slate600, height: 1.5),
        ),
        if (product.variants.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            '${AppI18n.t(lang, 'Color / Edition:', 'ពណ៌ / ម៉ូដែល៖')} $_selectedVariant',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: product.variants.map((v) {
              final selected = v.name == _selectedVariant;
              return InkWell(
                onTap: () => _selectVariant(v),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.slate900 : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppColors.slate900 : AppColors.border,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: AppColors.parseHex(v.colorHex),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white70),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        v.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.slate800,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildLowerSections(
    StoreState store,
    ProductModel product,
    String lang,
    List<ProductModel> related, {
    required bool isWide,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (product.specs.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppI18n.t(lang, 'Hardware Specifications', 'លក្ខណៈបច្ចេកទេស'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CompactTogglePill(
                      label: AppI18n.t(lang, 'Cards', 'កាត'),
                      selected: !_specsTableMode,
                      onTap: () => setState(() => _specsTableMode = false),
                    ),
                    _CompactTogglePill(
                      label: AppI18n.t(lang, 'Table', 'តារាង'),
                      selected: _specsTableMode,
                      onTap: () => setState(() => _specsTableMode = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!_specsTableMode)
            Builder(
              builder: (context) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: product.specs.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isWide ? 3 : 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: (78.0 * textScale).ceilToDouble(),
                  ),
                  itemBuilder: (_, idx) {
                    final entry = product.specs.entries.elementAt(idx);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                      Text(
                        entry.key.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
              },
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: product.specs.entries.toList().asMap().entries.map((item) {
                    final idx = item.key;
                    final entry = item.value;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      color: idx.isEven ? AppColors.background : AppColors.surface,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.slate600,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              entry.value,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.slate900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
        if (product.inBox.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      AppI18n.t(lang, 'In the Box', 'សម្ភារៈក្នុងប្រអប់'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: product.inBox.asMap().entries.map(
                        (e) => Text(
                          '${e.key + 1}. ${e.value}',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.slate700),
                        ),
                      ).toList(),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                AppI18n.t(lang, 'Customer Reviews', 'មតិយោបល់អតិថិជន'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _openWriteReviewSheet(store),
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: Text(AppI18n.t(lang, 'Write Review', 'សរសេរមតិ')),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              AppI18n.t(
                lang,
                'No reviews yet. Be the first to review this hardware!',
                'មិនទាន់មានមតិយោបល់នៅឡើយទេ។ ក្លាយជាអ្នកដំបូង!',
              ),
              style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
            ),
          )
        else
          ..._reviews.map((rev) {
            final voted = store.hasVotedHelpful(rev.id);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                rev.author,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                              ),
                            ),
                            if (rev.verified) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.verified_rounded, size: 14, color: AppColors.success),
                            ],
                          ],
                        ),
                      ),
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < rev.rating.round()
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 14,
                            color: AppColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${lang == 'km' && rev.locationKm != null ? rev.locationKm : rev.location} · ${rev.date}',
                    style: const TextStyle(fontSize: 11, color: AppColors.slate400),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lang == 'km' && rev.titleKm != null ? rev.titleKm! : rev.title,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lang == 'km' && rev.commentKm != null ? rev.commentKm! : rev.comment,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.slate600, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: voted
                          ? null
                          : () async {
                              if (!store.isAuthenticated) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppI18n.t(
                                        lang,
                                        'Please sign in to vote reviews helpful.',
                                        'សូមចូលគណនីជាមុនដើម្បីបោះឆ្នោត។',
                                      ),
                                    ),
                                  ),
                                );
                                return;
                              }
                              try {
                                await store.markReviewHelpful(product.id, rev.id);
                                if (!mounted) return;
                                setState(() {
                                  _reviews = _reviews
                                      .map((r) => r.id == rev.id
                                          ? r.copyWith(helpful: r.helpful + 1)
                                          : r)
                                      .toList();
                                });
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
                              }
                            },
                      icon: Icon(
                        Icons.thumb_up_outlined,
                        size: 14,
                        color: voted ? AppColors.primary : AppColors.slate600,
                      ),
                      label: Text('${AppI18n.t(lang, 'Helpful', 'មានប្រយោជន៍')} (${rev.helpful})'),
                    ),
                  ),
                ],
              ),
            );
          }),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            AppI18n.t(lang, 'Related Hardware', 'ផលិតផលពាក់ព័ន្ធ'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: related.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final rel = related[idx];
                return SizedBox(
                  width: 158,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(
                            productId: rel.id,
                            initialProduct: rel,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 106,
                            width: double.infinity,
                            child: Center(child: SmartImage(source: rel.image)),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Text(
                              rel.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFormatters.formatUsd(rel.price),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _CompactTogglePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CompactTogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x0D0F172A),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.slate950 : AppColors.slate500,
          ),
        ),
      ),
    );
  }
}

class _FloatingGalleryBtn extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;

  const _FloatingGalleryBtn({
    required this.tooltip,
    required this.icon,
    this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: const Color(0x1F0F172A),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: iconColor ?? AppColors.slate900),
          ),
        ),
      ),
    );
  }
}
