import '../models/category.dart';
import '../models/product.dart';
import 'api_client.dart';

class CatalogService {
  final ApiClient _api;

  const CatalogService(this._api);

  Future<List<CategoryModel>> fetchCategories() async {
    final res = await _api.get('/categories');
    final raw = res['data'];
    if (raw is! List) return [];
    return raw.whereType<Map<String, dynamic>>().map(CategoryModel.fromJson).toList();
  }

  Future<({List<ProductModel> products, int total, int page, int totalPages})> fetchProducts({
    String? category,
    String? subcategory,
    String? search,
    bool? featured,
    bool? bestSeller,
    bool? inStock,
    double? minPrice,
    double? maxPrice,
    String sort = 'featured',
    int page = 1,
    int limit = 100,
  }) async {
    final params = <String, String>{
      'sort': sort,
      'page': '$page',
      'limit': '$limit',
    };
    if (category != null && category.isNotEmpty && category != 'all') {
      params['category'] = category;
    }
    if (subcategory != null && subcategory.isNotEmpty) {
      params['subcategory'] = subcategory;
    }
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (featured == true) params['featured'] = 'true';
    if (bestSeller == true) params['bestSeller'] = 'true';
    if (inStock == true) params['inStock'] = 'true';
    if (minPrice != null) params['minPrice'] = '$minPrice';
    if (maxPrice != null) params['maxPrice'] = '$maxPrice';

    final res = await _api.get('/products', queryParameters: params);
    final rawList = res['data'];
    final products = rawList is List
        ? rawList.whereType<Map<String, dynamic>>().map(ProductModel.fromJson).toList()
        : <ProductModel>[];

    final pagination = res['pagination'] is Map ? res['pagination'] as Map : const {};
    return (
      products: products,
      total: (pagination['total'] is num) ? (pagination['total'] as num).toInt() : products.length,
      page: (pagination['page'] is num) ? (pagination['page'] as num).toInt() : page,
      totalPages: (pagination['totalPages'] is num) ? (pagination['totalPages'] as num).toInt() : 1,
    );
  }

  Future<ProductModel?> fetchProductById(String idOrSlug) async {
    final res = await _api.get('/products/${Uri.encodeComponent(idOrSlug)}');
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return ProductModel.fromJson(data);
    }
    return null;
  }

  Future<List<ProductReview>> fetchProductReviews(String productId) async {
    final res = await _api.get('/products/${Uri.encodeComponent(productId)}/reviews');
    final raw = res['data'];
    if (raw is! List) return [];
    return raw.whereType<Map<String, dynamic>>().map(ProductReview.fromJson).toList();
  }

  Future<({ProductReview review, double rating, int reviewsCount})> addProductReview(
    String productId, {
    required String author,
    required int rating,
    required String title,
    required String comment,
  }) async {
    final res = await _api.post(
      '/products/${Uri.encodeComponent(productId)}/reviews',
      body: {
        'author': author.trim(),
        'rating': rating,
        'title': title.trim(),
        'comment': comment.trim(),
      },
    );
    final data = res['data'] is Map<String, dynamic>
        ? res['data'] as Map<String, dynamic>
        : <String, dynamic>{};
    final meta = res['meta'] is Map ? res['meta'] as Map : const {};
    return (
      review: ProductReview.fromJson(data),
      rating: (meta['rating'] is num) ? (meta['rating'] as num).toDouble() : rating.toDouble(),
      reviewsCount: (meta['reviewsCount'] is num) ? (meta['reviewsCount'] as num).toInt() : 1,
    );
  }

  Future<int> markReviewHelpful(String productId, String reviewId) async {
    final res = await _api.post(
      '/products/${Uri.encodeComponent(productId)}/reviews/${Uri.encodeComponent(reviewId)}/helpful',
      body: {},
    );
    final data = res['data'];
    if (data is Map && data['helpful'] is num) {
      return (data['helpful'] as num).toInt();
    }
    return 0;
  }
}
