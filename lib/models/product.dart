import '../core/utils/formatters.dart';

class ProductVariant {
  final String id;
  final String name;
  final String colorHex;
  final String image;
  final bool inStock;

  const ProductVariant({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.image,
    required this.inStock,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json, {String fallbackImage = ''}) {
    final rawImg = json['image']?.toString();
    final resolvedImg = (rawImg != null && rawImg.isNotEmpty && !rawImg.contains('unsplash.com'))
        ? AppFormatters.resolveImageUrl(rawImg)
        : fallbackImage;
    return ProductVariant(
      id: (json['id'] ?? json['name'] ?? '').toString(),
      name: (json['name'] ?? 'Standard').toString(),
      colorHex: (json['colorHex'] ?? '#18181b').toString(),
      image: resolvedImg,
      inStock: json['inStock'] != false,
    );
  }
}

class ProductReview {
  final String id;
  final String productId;
  final String author;
  final String location;
  final String? locationKm;
  final double rating;
  final String date;
  final String? dateKm;
  final bool verified;
  final String title;
  final String? titleKm;
  final String comment;
  final String? commentKm;
  final int helpful;
  final String? createdAt;

  const ProductReview({
    required this.id,
    required this.productId,
    required this.author,
    required this.location,
    this.locationKm,
    required this.rating,
    required this.date,
    this.dateKm,
    required this.verified,
    required this.title,
    this.titleKm,
    required this.comment,
    this.commentKm,
    required this.helpful,
    this.createdAt,
  });

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    return ProductReview(
      id: (json['id'] ?? '').toString(),
      productId: (json['productId'] ?? '').toString(),
      author: (json['author'] ?? 'Customer').toString(),
      location: (json['location'] ?? 'Phnom Penh, Cambodia').toString(),
      locationKm: json['locationKm']?.toString(),
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : 5.0,
      date: (json['date'] ?? '').toString(),
      dateKm: json['dateKm']?.toString(),
      verified: json['verified'] == true,
      title: (json['title'] ?? 'Verified Review').toString(),
      titleKm: json['titleKm']?.toString(),
      comment: (json['comment'] ?? '').toString(),
      commentKm: json['commentKm']?.toString(),
      helpful: (json['helpful'] is num) ? (json['helpful'] as num).toInt() : 0,
      createdAt: json['createdAt']?.toString(),
    );
  }

  ProductReview copyWith({int? helpful}) {
    return ProductReview(
      id: id,
      productId: productId,
      author: author,
      location: location,
      locationKm: locationKm,
      rating: rating,
      date: date,
      dateKm: dateKm,
      verified: verified,
      title: title,
      titleKm: titleKm,
      comment: comment,
      commentKm: commentKm,
      helpful: helpful ?? this.helpful,
      createdAt: createdAt,
    );
  }
}

class ProductModel {
  final String id;
  final String slug;
  final String name;
  final String tagline;
  final String description;
  final double price;
  final double? originalPrice;
  final int stock;
  final double rating;
  final int reviewsCount;
  final String? badge;
  final String category;
  final String categoryId;
  final String categoryName;
  final String? subcategory;
  final String? subcategorySlug;
  final String? sku;
  final String image;
  final String secondaryImage;
  final List<String> gallery;
  final List<ProductVariant> variants;
  final Map<String, String> specs;
  final List<String> inBox;
  final String? warranty;
  final bool isFeatured;
  final bool isBestSeller;
  final int sortOrder;
  final List<ProductReview> reviews;

  const ProductModel({
    required this.id,
    required this.slug,
    required this.name,
    required this.tagline,
    required this.description,
    required this.price,
    this.originalPrice,
    required this.stock,
    required this.rating,
    required this.reviewsCount,
    this.badge,
    required this.category,
    required this.categoryId,
    required this.categoryName,
    this.subcategory,
    this.subcategorySlug,
    this.sku,
    required this.image,
    required this.secondaryImage,
    required this.gallery,
    required this.variants,
    required this.specs,
    required this.inBox,
    this.warranty,
    required this.isFeatured,
    required this.isBestSeller,
    required this.sortOrder,
    required this.reviews,
  });

  int get discountPercent {
    if (originalPrice == null || originalPrice! <= price || originalPrice! <= 0) return 0;
    return (((originalPrice! - price) / originalPrice!) * 100).round();
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final primaryImage = AppFormatters.resolveImageUrl(
      json['image']?.toString() ??
          (json['images'] is List && (json['images'] as List).isNotEmpty
              ? (json['images'] as List).first.toString()
              : null),
    );

    final rawGallery = json['gallery'] ?? json['images'] ?? [primaryImage];
    final gallerySet = <String>{};
    if (rawGallery is List) {
      for (final item in rawGallery) {
        gallerySet.add(AppFormatters.resolveImageUrl(item?.toString()));
      }
    }
    if (gallerySet.isEmpty) gallerySet.add(primaryImage);

    final rawVariants = json['variants'];
    final variants = rawVariants is List
        ? rawVariants
            .whereType<Map<String, dynamic>>()
            .map((v) => ProductVariant.fromJson(v, fallbackImage: primaryImage))
            .toList()
        : <ProductVariant>[];

    for (final v in variants) {
      if (v.image.isNotEmpty) gallerySet.add(v.image);
    }

    final gallery = gallerySet.toList();
    final secondaryImage = json['secondaryImage'] != null
        ? AppFormatters.resolveImageUrl(json['secondaryImage'].toString())
        : (gallery.length > 1 ? gallery[1] : primaryImage);

    final specsMap = <String, String>{};
    if (json['specs'] is Map) {
      (json['specs'] as Map).forEach((k, v) {
        specsMap[k.toString()] = v.toString();
      });
    }

    final inBoxList = json['inBox'] is List
        ? (json['inBox'] as List).map((e) => e.toString()).toList()
        : <String>[];

    final reviewsList = json['reviews'] is List
        ? (json['reviews'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ProductReview.fromJson)
            .toList()
        : <ProductReview>[];

    final rawOrig = json['originalPrice'];
    final origPrice = rawOrig is num ? rawOrig.toDouble() : double.tryParse('$rawOrig');

    return ProductModel(
      id: (json['id'] ?? json['slug'] ?? '').toString(),
      slug: (json['slug'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? 'TechTonic Device').toString(),
      tagline: (json['tagline'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : (double.tryParse('${json['price']}') ?? 0),
      originalPrice: origPrice,
      stock: (json['stock'] is num) ? (json['stock'] as num).toInt() : 0,
      rating: (json['rating'] is num) ? (json['rating'] as num).toDouble() : 0.0,
      reviewsCount: (json['reviewsCount'] is num) ? (json['reviewsCount'] as num).toInt() : reviewsList.length,
      badge: json['badge']?.toString(),
      category: (json['categoryName'] ?? json['category'] ?? 'Hardware').toString(),
      categoryId: (json['categoryId'] ?? json['category'] ?? '').toString(),
      categoryName: (json['categoryName'] ?? json['category'] ?? '').toString(),
      subcategory: json['subcategory']?.toString(),
      subcategorySlug: json['subcategorySlug']?.toString(),
      sku: json['sku']?.toString(),
      image: primaryImage,
      secondaryImage: secondaryImage,
      gallery: gallery,
      variants: variants,
      specs: specsMap,
      inBox: inBoxList,
      warranty: json['warranty']?.toString(),
      isFeatured: json['isFeatured'] == true || json['featured'] == true,
      isBestSeller: json['isBestSeller'] == true,
      sortOrder: (json['sortOrder'] is num) ? (json['sortOrder'] as num).toInt() : 999,
      reviews: reviewsList,
    );
  }
}
