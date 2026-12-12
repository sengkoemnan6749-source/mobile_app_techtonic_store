import '../core/utils/formatters.dart';

class Subcategory {
  final String name;
  final String slug;

  const Subcategory({required this.name, required this.slug});

  factory Subcategory.fromJson(Map<String, dynamic> json) {
    return Subcategory(
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
    );
  }
}

class CategoryModel {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String image;
  final String badge;
  final int itemCount;
  final int sortOrder;
  final List<Subcategory> subcategories;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.image,
    required this.badge,
    required this.itemCount,
    required this.sortOrder,
    required this.subcategories,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['subcategories'];
    final subs = rawSubs is List
        ? rawSubs.whereType<Map<String, dynamic>>().map(Subcategory.fromJson).toList()
        : <Subcategory>[];

    return CategoryModel(
      id: (json['id'] ?? json['slug'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? json['id'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      image: AppFormatters.resolveImageUrl(json['image']?.toString()),
      badge: (json['badge'] ?? '').toString(),
      itemCount: (json['itemCount'] is num) ? (json['itemCount'] as num).toInt() : 0,
      sortOrder: (json['sortOrder'] is num) ? (json['sortOrder'] as num).toInt() : 999,
      subcategories: subs,
    );
  }
}
