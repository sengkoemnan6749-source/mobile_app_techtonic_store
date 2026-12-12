import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/i18n.dart';
import '../models/product.dart';
import '../state/app_state.dart';
import 'smart_image.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final wishlisted = store.isInWishlist(product.id);
    final discount = product.discountPercent;
    final outOfStock = product.stock <= 0;
    final freeShipThreshold = store.shippingConfig.freeShippingThreshold;
    final isFreeShipping = freeShipThreshold <= 0 || product.price >= freeShipThreshold;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDF0F7)),
        boxShadow: AppColors.softCardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fixed-height studio pedestal stage with top-right heart & bottom-right red discount pill
              SizedBox(
                height: 126,
                width: double.infinity,
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      margin: const EdgeInsets.fromLTRB(7, 7, 7, 0),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6FA),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SmartImage(
                        source: product.image,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: InkWell(
                        onTap: () => store.toggleWishlist(product),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x140F172A),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            wishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            size: 16,
                            color: wishlisted ? AppColors.discountRed : AppColors.slate600,
                          ),
                        ),
                      ),
                    ),
                    if (discount > 0 && !outOfStock)
                      Positioned(
                        bottom: 7,
                        right: 13,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.discountRed,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '-$discount%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    if (outOfStock)
                      Positioned(
                        bottom: 7,
                        right: 13,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.slate900.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            AppI18n.t(lang, 'Sold out', 'អស់'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Product Title, Dual Price / Free Shipping & Royal Blue Quick-Add
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                          height: 1.22,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        AppFormatters.formatUsd(product.price),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.slate950,
                                        ),
                                      ),
                                    ),
                                    if (product.originalPrice != null &&
                                        product.originalPrice! > product.price) ...[
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          AppFormatters.formatUsd(product.originalPrice),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.slate400,
                                            decoration: TextDecoration.lineThrough,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  isFreeShipping
                                      ? AppI18n.t(lang, 'Free Shipping', 'ដឹកជញ្ជូនឥតគិតថ្លៃ')
                                      : AppFormatters.formatKhr(product.price),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isFreeShipping ? AppColors.success : AppColors.slate500,
                                    fontWeight: isFreeShipping ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            key: ValueKey('quick_add_${product.id}'),
                            color: outOfStock ? AppColors.surfaceMuted : AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              onTap: outOfStock
                                  ? null
                                  : () {
                                      store.addToCart(product, quantity: 1);
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              AppI18n.t(
                                                lang,
                                                'Added ${product.name} to cart',
                                                'បានបន្ថែម ${product.name} ទៅក្នុងកន្ត្រក',
                                              ),
                                            ),
                                            duration: const Duration(seconds: 2),
                                          ),
                                        );
                                    },
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 30,
                                height: 30,
                                child: Icon(
                                  outOfStock ? Icons.block_rounded : Icons.add_rounded,
                                  size: 17,
                                  color: outOfStock ? AppColors.slate400 : AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
