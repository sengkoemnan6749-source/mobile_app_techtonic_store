import '../core/utils/formatters.dart';

class CartItem {
  final String id;
  final String name;
  final double price;
  final double? originalPrice;
  final String image;
  final String category;
  final String variant;
  final int quantity;

  const CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.originalPrice,
    required this.image,
    required this.category,
    required this.variant,
    required this.quantity,
  });

  double get lineTotal => (price * quantity * 100).round() / 100;

  CartItem copyWith({int? quantity, String? variant, String? image}) {
    return CartItem(
      id: id,
      name: name,
      price: price,
      originalPrice: originalPrice,
      image: image ?? this.image,
      category: category,
      variant: variant ?? this.variant,
      quantity: quantity ?? this.quantity,
    );
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final orig = json['originalPrice'];
    return CartItem(
      id: (json['id'] ?? json['productId'] ?? '').toString(),
      name: (json['name'] ?? 'Item').toString(),
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : (double.tryParse('${json['price']}') ?? 0),
      originalPrice: orig is num ? orig.toDouble() : double.tryParse('$orig'),
      image: AppFormatters.resolveImageUrl(json['image']?.toString()),
      category: (json['category'] ?? '').toString(),
      variant: (json['selectedVariant'] ?? json['variant'] ?? 'Standard').toString(),
      quantity: (json['quantity'] is num) ? (json['quantity'] as num).toInt().clamp(1, 99) : 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      if (originalPrice != null) 'originalPrice': originalPrice,
      'image': image,
      'category': category,
      'variant': variant,
      'selectedVariant': variant,
      'quantity': quantity,
    };
  }
}
