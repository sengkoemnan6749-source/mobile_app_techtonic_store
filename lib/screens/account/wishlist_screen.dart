import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/i18n.dart';
import '../../core/utils/responsive.dart';
import '../../state/app_state.dart';
import '../../widgets/smart_image.dart';
import '../product/product_detail_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoreState>();
    final lang = store.language;
    final items = store.wishlist;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppI18n.t(lang, 'Saved Wishlist', 'បញ្ជីប្រាថ្នា')),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                store.moveAllWishlistToCart();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppI18n.t(lang, 'Moved all items to cart!', 'បានប្តូរទៅកន្ត្រកទាំងអស់!'))),
                );
              },
              child: Text(
                AppI18n.t(lang, 'Move All', 'ទិញទាំងអស់'),
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
      body: AppResponsive.constrainedBody(
        maxWidth: 820,
        child: items.isEmpty
            ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite_border_rounded, size: 48, color: AppColors.slate400),
                  const SizedBox(height: 10),
                  Text(AppI18n.t(lang, 'Your wishlist is empty', 'បញ្ជីប្រាថ្នាទទេ')),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final p = items[idx];
                return InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProductDetailScreen(productId: p.id, initialProduct: p),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SmartImage(source: p.image),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                AppFormatters.formatUsd(p.price),
                                style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: AppI18n.t(lang, 'Add to Cart', 'បន្ថែមទៅកន្ត្រក'),
                          onPressed: () {
                            store.addToCart(p);
                            store.toggleWishlist(p);
                          },
                          icon: const Icon(Icons.add_shopping_cart_rounded, color: AppColors.primary),
                        ),
                        IconButton(
                          onPressed: () => store.toggleWishlist(p),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.slate400),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}
