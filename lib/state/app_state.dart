import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/utils/validators.dart';
import '../models/cart_item.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/promo.dart';
import '../models/shipping.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/catalog_service.dart';
import '../services/firebase_auth_rest.dart';
import '../services/order_service.dart';
import '../services/payment_service.dart';
import '../services/support_service.dart';

typedef GoogleAuthTokens = ({
  String idToken,
  String? accessToken,
  String? displayName,
  String? photoUrl,
});

class StoreState extends ChangeNotifier {
  static const kHasSeenSplashKey = 'techtonic_has_seen_splash';
  static const _kLangKey = 'techtonic_lang';
  static const _kCartKey = 'techtonic_cart';
  static const _kWishlistKey = 'techtonic_wishlist';
  static const _kSavedCheckoutAddressKey = 'techtonic_saved_checkout_address';
  static const _kSavedCheckoutUnsyncedKey = 'techtonic_saved_checkout_unsynced';
  static const _kIdTokenKey = 'techtonic_firebase_token';
  static const _kRefreshTokenKey = 'techtonic_firebase_refresh_token';
  static const _k2faTokenKey = 'techtonic_user_2fa';
  static const _kApiUrlKey = 'techtonic_api_url';
  static const _kHelpfulKey = 'techtonic_helpful_reviews';

  late final ApiClient apiClient;
  late final FirebaseAuthRestService firebaseAuth;
  late final CatalogService catalogService;
  late final AuthService authService;
  late final OrderService orderService;
  late final PaymentService paymentService;
  late final SupportService supportService;

  SharedPreferences? _prefs;
  Timer? _syncDebounce;
  Timer? _promoDebounce;
  final Future<GoogleAuthTokens?> Function()? _customGoogleTokenFetcher;

  bool _localInitialized = false;
  bool _initialized = false;
  Future<void>? _initFuture;
  bool get initialized => _initialized;

  SavedAddress? _savedCheckoutAddress;
  bool _localAddressPendingSync = false;
  SavedAddress? get savedCheckoutAddress => _savedCheckoutAddress;

  SavedAddress? get preferredCheckoutAddress {
    if (_localAddressPendingSync && _savedCheckoutAddress != null) {
      return _savedCheckoutAddress;
    }
    return _resolveServerDefaultAddress(_user) ?? _savedCheckoutAddress;
  }

  String _language = 'en';
  String get language => _language;
  bool get isKhmer => _language == 'km';

  bool _apiOnline = true;
  bool get apiOnline => _apiOnline;

  String get apiBaseUrl => apiClient.baseUrl;

  // Catalog state
  List<CategoryModel> _categories = [];
  List<CategoryModel> get categories => _categories;

  List<ProductModel> _products = [];
  List<ProductModel> get products => _products;

  List<PromoCodeModel> _activePromos = [];
  List<PromoCodeModel> get activePromos => _activePromos;

  ShippingConfig _shippingConfig = ShippingConfig.defaults;
  ShippingConfig get shippingConfig => _shippingConfig;

  bool _catalogLoading = false;
  bool get catalogLoading => _catalogLoading;

  String? _catalogError;
  String? get catalogError => _catalogError;

  // Auth state
  String? _refreshToken;
  UserProfile? _user;
  UserProfile? get user => _user;
  bool get isAuthenticated => _user != null;

  String? _pending2faEmail;
  String? get pending2faEmail => _pending2faEmail;

  bool _authLoading = false;
  bool get authLoading => _authLoading;

  // Cart & Promo state
  List<CartItem> _cart = [];
  List<CartItem> get cart => _cart;

  String _promoCode = '';
  String get promoCode => _promoCode;

  double _discount = 0.0;

  // Wishlist state
  List<ProductModel> _wishlist = [];
  List<ProductModel> get wishlist => _wishlist;

  // Orders state
  List<OrderModel> _orders = [];
  List<OrderModel> get orders => _orders;
  bool _ordersLoading = false;
  bool get ordersLoading => _ordersLoading;

  // Helpful votes cache
  Set<String> _helpfulVoted = {};
  bool hasVotedHelpful(String reviewId) => _helpfulVoted.contains(reviewId);

  StoreState({
    ApiClient? customApiClient,
    FirebaseAuthRestService? customFirebaseAuth,
    Future<GoogleAuthTokens?> Function()? customGoogleTokenFetcher,
  }) : _customGoogleTokenFetcher = customGoogleTokenFetcher {
    apiClient = customApiClient ?? ApiClient();
    firebaseAuth = customFirebaseAuth ?? FirebaseAuthRestService();
    apiClient.onRefreshToken = _handleRefreshToken;
    catalogService = CatalogService(apiClient);
    authService = AuthService(apiClient);
    orderService = OrderService(apiClient);
    paymentService = PaymentService(apiClient);
    supportService = SupportService(apiClient);
  }

  Future<void> initLocal({SharedPreferences? prefs}) async {
    if (_localInitialized && prefs == null) return;
    _prefs = prefs ?? await SharedPreferences.getInstance();

    final savedUrl = _prefs?.getString(_kApiUrlKey);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      apiClient.setBaseUrl(savedUrl);
    }

    final savedLang = _prefs?.getString(_kLangKey);
    _language = savedLang == 'km' ? 'km' : 'en';

    _loadLocalCartAndWishlist();
    _loadSavedCheckoutAddress();

    final savedHelpful = _prefs?.getStringList(_kHelpfulKey) ?? [];
    _helpfulVoted = savedHelpful.toSet();

    apiClient.authToken = _prefs?.getString(_kIdTokenKey);
    _refreshToken = _prefs?.getString(_kRefreshTokenKey);
    apiClient.user2faToken = _prefs?.getString(_k2faTokenKey);

    _localInitialized = true;
    notifyListeners();
  }

  Future<void> init() {
    if (_initialized) return Future.value();
    return _initFuture ??= _runInit();
  }

  Future<void> _runInit() async {
    try {
      await initLocal();
      _initialized = true;
      notifyListeners();

      await refreshCatalog();
      if (apiClient.authToken != null && apiClient.authToken!.isNotEmpty) {
        await _restoreAuthenticatedSession();
      }
    } finally {
      _initFuture = null;
    }
  }

  void _loadSavedCheckoutAddress() {
    _localAddressPendingSync = _prefs?.getBool(_kSavedCheckoutUnsyncedKey) ?? false;
    try {
      final raw = _prefs?.getString(_kSavedCheckoutAddressKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _savedCheckoutAddress = SavedAddress.fromJson(decoded);
          return;
        }
      }
    } catch (_) {}
    _savedCheckoutAddress = null;
  }

  SavedAddress? _resolveServerDefaultAddress(UserProfile? profile) {
    if (profile == null || profile.savedAddresses.isEmpty) return null;
    return profile.savedAddresses.firstWhere(
      (a) => a.isDefault,
      orElse: () => profile.savedAddresses.first,
    );
  }

  Future<void> _writeLocalSavedAddress(
    SavedAddress? address, {
    bool pendingSync = false,
  }) async {
    _prefs ??= await SharedPreferences.getInstance();
    _savedCheckoutAddress = address;
    _localAddressPendingSync = pendingSync;
    if (address == null) {
      await _prefs?.remove(_kSavedCheckoutAddressKey);
      await _prefs?.remove(_kSavedCheckoutUnsyncedKey);
    } else {
      await _prefs?.setString(_kSavedCheckoutAddressKey, jsonEncode(address.toJson()));
      await _prefs?.setBool(_kSavedCheckoutUnsyncedKey, pendingSync);
    }
  }

  bool _addressesMatch(SavedAddress a, SavedAddress b) {
    String norm(String v) => v.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return norm(a.fullName) == norm(b.fullName) &&
        norm(a.phone) == norm(b.phone) &&
        norm(a.address) == norm(b.address) &&
        norm(a.city) == norm(b.city) &&
        norm(a.province) == norm(b.province);
  }

  void _loadLocalCartAndWishlist() {
    try {
      final rawCart = _prefs?.getString(_kCartKey);
      if (rawCart != null && rawCart.isNotEmpty) {
        final decoded = jsonDecode(rawCart);
        if (decoded is List) {
          _cart = decoded
              .whereType<Map<String, dynamic>>()
              .map(CartItem.fromJson)
              .toList();
        }
      }
    } catch (_) {
      _cart = [];
    }

    try {
      final rawWish = _prefs?.getString(_kWishlistKey);
      if (rawWish != null && rawWish.isNotEmpty) {
        final decoded = jsonDecode(rawWish);
        if (decoded is List) {
          _wishlist = decoded
              .whereType<Map<String, dynamic>>()
              .map(ProductModel.fromJson)
              .toList();
        }
      }
    } catch (_) {
      _wishlist = [];
    }
  }

  Future<String?> _handleRefreshToken() async {
    final rt = _refreshToken;
    if (rt == null || rt.isEmpty) return null;
    final refreshed = await firebaseAuth.refreshIdToken(rt);
    if (refreshed == null) return null;
    apiClient.authToken = refreshed.idToken;
    _refreshToken = refreshed.refreshToken;
    await _prefs?.setString(_kIdTokenKey, refreshed.idToken);
    await _prefs?.setString(_kRefreshTokenKey, refreshed.refreshToken);
    return refreshed.idToken;
  }

  Future<void> _restoreAuthenticatedSession() async {
    try {
      final twoFactor = await authService.getTwoFactorStatus();
      if (twoFactor.enabled && !twoFactor.verified) {
        _pending2faEmail = _user?.email ?? 'Verified Account';
        _user = null;
        notifyListeners();
        return;
      }
      final profile = await authService.getMe();
      if (profile != null) {
        _applySignedInProfile(profile);
        await refreshOrders();
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.code == 'TOKEN_REVOKED') {
        await _clearTokensOnly();
      } else if (e.code == 'USER_2FA_REQUIRED') {
        _pending2faEmail = 'Account';
        _user = null;
      }
      notifyListeners();
    } catch (_) {
      // Keep offline gracefully
    }
  }

  Future<void> _clearTokensOnly() async {
    apiClient.authToken = null;
    apiClient.user2faToken = null;
    _refreshToken = null;
    _user = null;
    _pending2faEmail = null;
    _orders = [];
    _savedCheckoutAddress = null;
    _localAddressPendingSync = false;
    await _prefs?.remove(_kIdTokenKey);
    await _prefs?.remove(_kRefreshTokenKey);
    await _prefs?.remove(_k2faTokenKey);
    await _prefs?.remove(_kSavedCheckoutAddressKey);
    await _prefs?.remove(_kSavedCheckoutUnsyncedKey);
  }

  void _applySignedInProfile(UserProfile profile) {
    _user = profile;
    _pending2faEmail = null;
    if (profile.preferredLanguage == 'km' || profile.preferredLanguage == 'en') {
      _language = profile.preferredLanguage;
      _prefs?.setString(_kLangKey, _language);
    }
    final serverDefault = _resolveServerDefaultAddress(profile);
    if (serverDefault != null && !_localAddressPendingSync) {
      unawaited(_writeLocalSavedAddress(serverDefault, pendingSync: false));
    }

    // Merge server cart/wishlist with local items cleanly
    if (profile.cart.isNotEmpty) {
      final merged = <CartItem>[..._cart];
      final keys = _cart.map((c) => '${c.id}::${c.variant}').toSet();
      for (final item in profile.cart) {
        final key = '${item.id}::${item.variant}';
        if (!keys.contains(key)) {
          keys.add(key);
          merged.add(item);
        }
      }
      _cart = merged;
      _persistCart();
    }

    if (profile.wishlist.isNotEmpty) {
      final merged = <ProductModel>[..._wishlist];
      final ids = _wishlist.map((w) => w.id).toSet();
      for (final item in profile.wishlist) {
        if (!ids.contains(item.id)) {
          ids.add(item.id);
          merged.add(item);
        }
      }
      _wishlist = merged;
      _persistWishlist();
    }

    notifyListeners();
  }

  Future<void> updateApiBaseUrl(String newUrl) async {
    final trimmed = newUrl.trim();
    if (trimmed.isEmpty) {
      apiClient.setBaseUrl(AppConfig.defaultApiBaseUrl);
      await _prefs?.remove(_kApiUrlKey);
    } else {
      apiClient.setBaseUrl(trimmed);
      await _prefs?.setString(_kApiUrlKey, apiClient.baseUrl);
    }
    notifyListeners();
    await refreshCatalog();
  }

  Future<void> setLanguage(String lang) async {
    final normalized = lang == 'km' ? 'km' : 'en';
    if (_language == normalized) return;
    _language = normalized;
    await _prefs?.setString(_kLangKey, normalized);
    notifyListeners();
    if (isAuthenticated) {
      authService.updateProfile(preferredLanguage: normalized).catchError((_) => null);
    }
  }

  Future<void> refreshCatalog() async {
    _catalogLoading = true;
    _catalogError = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        catalogService.fetchCategories(),
        catalogService.fetchProducts(limit: 100),
        orderService.fetchShippingConfig(),
        orderService.fetchActivePromos(),
        supportService.checkHealth(),
      ]);

      _categories = results[0] as List<CategoryModel>;
      final prodRes = results[1] as ({List<ProductModel> products, int total, int page, int totalPages});
      _products = prodRes.products;
      _shippingConfig = results[2] as ShippingConfig;
      _activePromos = results[3] as List<PromoCodeModel>;
      _apiOnline = results[4] as bool;
    } catch (e) {
      _catalogError = e.toString();
      _apiOnline = false;
    } finally {
      _catalogLoading = false;
      notifyListeners();
    }
  }

  ProductModel? findProductById(String id) {
    for (final p in _products) {
      if (p.id == id || p.slug == id) return p;
    }
    return null;
  }

  // Cart getters
  int get cartCount => _cart.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal {
    final sum = _cart.fold<double>(0, (acc, item) => acc + item.price * item.quantity);
    return (sum * 100).round() / 100;
  }

  double get defaultShippingFee {
    if (_cart.isEmpty) return 0.0;
    return _shippingConfig.resolveFee(null, subtotal).shippingFee;
  }

  double get discountAmount {
    if (_cart.isEmpty) return 0.0;
    final capped = _discount.clamp(0.0, subtotal);
    return (capped * 100).round() / 100;
  }

  double get total {
    if (_cart.isEmpty) return 0.0;
    final val = (subtotal + defaultShippingFee - discountAmount).clamp(0.0, double.infinity);
    return (val * 100).round() / 100;
  }

  void addToCart(
    ProductModel product, {
    int quantity = 1,
    String? variant,
    String? image,
  }) {
    final chosenVariant = (variant != null && variant.isNotEmpty)
        ? variant
        : (product.variants.isNotEmpty ? product.variants.first.name : 'Standard');
    final chosenImage = (image != null && image.isNotEmpty) ? image : product.image;

    final idx = _cart.indexWhere(
      (item) => item.id == product.id && item.variant == chosenVariant,
    );
    if (idx != -1) {
      final current = _cart[idx];
      final maxStock = product.stock > 0 ? product.stock : 99;
      final nextQty = (current.quantity + quantity).clamp(1, maxStock);
      _cart[idx] = current.copyWith(quantity: nextQty);
    } else {
      _cart.add(
        CartItem(
          id: product.id,
          name: product.name,
          price: product.price,
          originalPrice: product.originalPrice,
          image: chosenImage,
          category: product.categoryName.isNotEmpty ? product.categoryName : product.category,
          variant: chosenVariant,
          quantity: quantity.clamp(1, 99),
        ),
      );
    }

    _persistCart();
    _scheduleStateSync();
    _schedulePromoRevalidation();
    notifyListeners();
  }

  void updateCartQuantity(String productId, String variant, int nextQty) {
    if (nextQty <= 0) {
      removeFromCart(productId, variant: variant);
      return;
    }
    final idx = _cart.indexWhere(
      (item) => item.id == productId && item.variant == variant,
    );
    if (idx != -1) {
      _cart[idx] = _cart[idx].copyWith(quantity: nextQty.clamp(1, 99));
      _persistCart();
      _scheduleStateSync();
      _schedulePromoRevalidation();
      notifyListeners();
    }
  }

  void removeFromCart(String productId, {String? variant}) {
    _cart.removeWhere(
      (item) => item.id == productId && (variant == null || item.variant == variant),
    );
    if (_cart.isEmpty) {
      _discount = 0;
      _promoCode = '';
    }
    _persistCart();
    _scheduleStateSync();
    _schedulePromoRevalidation();
    notifyListeners();
  }

  void clearCart() {
    _cart = [];
    _discount = 0;
    _promoCode = '';
    _persistCart();
    _scheduleStateSync();
    notifyListeners();
  }

  Future<({bool success, String message})> applyPromo(String rawCode) async {
    final normalized = rawCode.trim().toUpperCase();
    if (normalized.isEmpty) {
      return (success: false, message: 'Please enter a promo code.');
    }
    try {
      final res = await orderService.validatePromo(normalized, subtotal);
      if (res.valid) {
        _promoCode = res.code;
        _discount = res.discountAmount;
        notifyListeners();
        return (
          success: true,
          message: res.message.isNotEmpty
              ? res.message
              : 'Promo code applied: \$${res.discountAmount.toStringAsFixed(2)} off!',
        );
      }
      return (success: false, message: 'Invalid promo code.');
    } catch (e) {
      return (success: false, message: e.toString());
    }
  }

  void removePromo() {
    _promoCode = '';
    _discount = 0;
    notifyListeners();
  }

  void _schedulePromoRevalidation() {
    _promoDebounce?.cancel();
    if (_promoCode.isEmpty) return;
    if (_cart.isEmpty || subtotal <= 0) {
      _promoCode = '';
      _discount = 0;
      return;
    }
    _promoDebounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final res = await orderService.validatePromo(_promoCode, subtotal);
        if (res.valid) {
          _discount = res.discountAmount;
        } else {
          _promoCode = '';
          _discount = 0;
        }
      } catch (_) {
        _promoCode = '';
        _discount = 0;
      }
      notifyListeners();
    });
  }

  // Wishlist methods
  bool isInWishlist(String productId) => _wishlist.any((w) => w.id == productId);

  void toggleWishlist(ProductModel product) {
    if (isInWishlist(product.id)) {
      _wishlist.removeWhere((w) => w.id == product.id);
    } else {
      _wishlist.add(product);
    }
    _persistWishlist();
    _scheduleStateSync();
    notifyListeners();
  }

  void moveAllWishlistToCart() {
    if (_wishlist.isEmpty) return;
    for (final p in _wishlist) {
      addToCart(p, quantity: 1);
    }
    _wishlist.clear();
    _persistWishlist();
    _scheduleStateSync();
    notifyListeners();
  }

  void _persistCart() {
    try {
      _prefs?.setString(_kCartKey, jsonEncode(_cart.map((c) => c.toJson()).toList()));
    } catch (_) {}
  }

  void _persistWishlist() {
    try {
      final list = _wishlist
          .map((w) => {
                'id': w.id,
                'slug': w.slug,
                'name': w.name,
                'tagline': w.tagline,
                'price': w.price,
                'originalPrice': w.originalPrice,
                'stock': w.stock,
                'rating': w.rating,
                'reviewsCount': w.reviewsCount,
                'image': w.image,
                'category': w.category,
                'categoryName': w.categoryName,
              })
          .toList();
      _prefs?.setString(_kWishlistKey, jsonEncode(list));
    } catch (_) {}
  }

  void _scheduleStateSync() {
    if (!isAuthenticated) return;
    _syncDebounce?.cancel();
    _syncDebounce = Timer(const Duration(milliseconds: 700), () {
      authService.syncState(cart: _cart, wishlist: _wishlist).catchError((_) {});
    });
  }

  // Auth methods
  Future<({bool success, bool requires2fa, String? message})> loginWithEmail(
    String email,
    String password,
  ) async {
    _authLoading = true;
    notifyListeners();
    try {
      final cred = await firebaseAuth.signInWithEmail(email, password);
      apiClient.authToken = cred.idToken;
      _refreshToken = cred.refreshToken;
      await _prefs?.setString(_kIdTokenKey, cred.idToken);
      await _prefs?.setString(_kRefreshTokenKey, cred.refreshToken);

      final twoFa = await authService.getTwoFactorStatus();
      if (twoFa.enabled && !twoFa.verified) {
        _pending2faEmail = cred.email;
        _user = null;
        return (success: false, requires2fa: true, message: null);
      }

      final profile = await authService.getMe();
      if (profile == null) {
        throw const ApiException('Unable to load user profile from server.');
      }
      _applySignedInProfile(profile);
      await authService.reportAudit('LOGIN_SUCCESS', 'Signed in via Mobile App');
      await refreshOrders();
      return (success: true, requires2fa: false, message: null);
    } catch (e) {
      return (success: false, requires2fa: false, message: e.toString());
    } finally {
      _authLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, String? message})> completeTwoFactorLogin({
    String? totpCode,
    String? recoveryCode,
  }) async {
    _authLoading = true;
    notifyListeners();
    try {
      final token = await authService.verifyTwoFactor(
        totpCode: totpCode,
        recoveryCode: recoveryCode,
      );
      if (token != null && token.isNotEmpty) {
        apiClient.user2faToken = token;
        await _prefs?.setString(_k2faTokenKey, token);
      }
      final profile = await authService.getMe();
      if (profile == null) {
        throw const ApiException('Unable to load user profile.');
      }
      _applySignedInProfile(profile);
      await authService.reportAudit('LOGIN_SUCCESS', 'Completed 2FA sign-in on Mobile App');
      await refreshOrders();
      return (success: true, message: null);
    } catch (e) {
      return (success: false, message: e.toString());
    } finally {
      _authLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, String? message})> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final gmailCheck = AppValidators.validateRegistrationGmail(cleanEmail);
    if (!gmailCheck.valid) {
      return (
        success: false,
        message: gmailCheck.reasonCode == 'ALIAS_NOT_ALLOWED'
            ? 'Alias emails with "+" are not allowed. Use your primary @gmail.com address.'
            : 'Only standard @gmail.com email addresses are allowed for registration.',
      );
    }

    final pwCheck = AppValidators.evaluatePassword(
      password,
      email: cleanEmail,
      fullName: fullName,
    );
    if (!pwCheck.isValid) {
      return (
        success: false,
        message:
            'Password must be 8+ chars with uppercase, lowercase, number, special char, and no common/personal words.',
      );
    }

    _authLoading = true;
    notifyListeners();
    try {
      await authService.checkRegistrationEmail(cleanEmail);
      final cred = await firebaseAuth.signUpWithEmail(
        email: cleanEmail,
        password: password,
        displayName: fullName.trim(),
      );
      apiClient.authToken = cred.idToken;
      _refreshToken = cred.refreshToken;
      await _prefs?.setString(_kIdTokenKey, cred.idToken);
      await _prefs?.setString(_kRefreshTokenKey, cred.refreshToken);

      final profile = await authService.updateProfile(
            fullName: fullName.trim(),
            phone: phone.trim(),
            preferredLanguage: _language,
          ) ??
          await authService.getMe();

      if (profile == null) {
        throw const ApiException('Unable to initialize user profile.');
      }
      _applySignedInProfile(profile);
      await authService.reportAudit('REGISTER_SUCCESS', 'Registered via Mobile App');
      await refreshOrders();
      return (success: true, message: null);
    } catch (e) {
      return (success: false, message: e.toString());
    } finally {
      _authLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, bool requires2fa, bool cancelled, String? message})> loginWithGoogle() async {
    _authLoading = true;
    notifyListeners();
    try {
      GoogleAuthTokens? tokens;
      if (_customGoogleTokenFetcher != null) {
        tokens = await _customGoogleTokenFetcher();
      } else {
        final googleSignIn = GoogleSignIn(
          scopes: const ['email', 'profile'],
          serverClientId: AppConfig.googleServerClientId,
        );
        final account = await googleSignIn.signIn();
        if (account == null) {
          return (success: false, requires2fa: false, cancelled: true, message: null);
        }
        final auth = await account.authentication;
        final googleIdToken = auth.idToken;
        if (googleIdToken == null || googleIdToken.isEmpty) {
          throw const ApiException(
            'Google ID token missing. Add your Android debug SHA-1 fingerprint in Firebase Console (+ Add fingerprint) and try again.',
          );
        }
        tokens = (
          idToken: googleIdToken,
          accessToken: auth.accessToken,
          displayName: account.displayName,
          photoUrl: account.photoUrl,
        );
      }

      if (tokens == null) {
        return (success: false, requires2fa: false, cancelled: true, message: null);
      }

      final cred = await firebaseAuth.signInWithGoogle(
        idToken: tokens.idToken,
        accessToken: tokens.accessToken,
      );
      apiClient.authToken = cred.idToken;
      _refreshToken = cred.refreshToken;
      await _prefs?.setString(_kIdTokenKey, cred.idToken);
      await _prefs?.setString(_kRefreshTokenKey, cred.refreshToken);

      final twoFa = await authService.getTwoFactorStatus();
      if (twoFa.enabled && !twoFa.verified) {
        _pending2faEmail = cred.email;
        _user = null;
        return (success: false, requires2fa: true, cancelled: false, message: null);
      }

      final loadedProfile = await authService.getMe();
      if (loadedProfile == null) {
        throw const ApiException('Unable to load user profile from server.');
      }
      var profile = loadedProfile;

      final fallbackName = (tokens.displayName ?? cred.displayName ?? '').trim();
      final fallbackAvatar = (tokens.photoUrl ?? cred.photoUrl ?? '').trim();
      if ((profile.avatar.isEmpty && fallbackAvatar.isNotEmpty) ||
          (profile.fullName.isEmpty && fallbackName.isNotEmpty)) {
        try {
          profile = await authService.updateProfile(
                fullName: profile.fullName.isEmpty && fallbackName.isNotEmpty ? fallbackName : null,
                avatar: profile.avatar.isEmpty && fallbackAvatar.isNotEmpty ? fallbackAvatar : null,
                preferredLanguage: _language,
              ) ??
              profile;
        } catch (_) {
          // Best-effort Google profile enrichment
        }
      }

      _applySignedInProfile(profile);
      await authService.reportAudit('LOGIN_SUCCESS', 'Signed in via Google OAuth (Mobile App)');
      await refreshOrders();
      return (success: true, requires2fa: false, cancelled: false, message: null);
    } on PlatformException catch (e) {
      final details = '${e.code} ${e.message ?? ''}'.toLowerCase();
      if (details.contains('canceled') || details.contains('cancelled')) {
        return (success: false, requires2fa: false, cancelled: true, message: null);
      }
      if (details.contains('sign_in_failed') || details.contains('10') || details.contains('12500')) {
        return (
          success: false,
          requires2fa: false,
          cancelled: false,
          message:
              'Google Sign-In configuration error (ApiException 10). Add your Android SHA-1 fingerprint in Firebase Console -> Project Settings -> + Add fingerprint.',
        );
      }
      return (
        success: false,
        requires2fa: false,
        cancelled: false,
        message: e.message ?? e.code,
      );
    } catch (e) {
      return (success: false, requires2fa: false, cancelled: false, message: e.toString());
    } finally {
      _authLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (apiClient.authToken != null) {
      await authService.reportAudit('LOGOUT', 'Signed out on Mobile App');
    }
    if (_customGoogleTokenFetcher == null) {
      try {
        await GoogleSignIn(serverClientId: AppConfig.googleServerClientId).signOut();
      } catch (_) {}
    }
    await _clearTokensOnly();
    notifyListeners();
  }

  Future<UserProfile?> updateUserProfile({
    String? fullName,
    String? phone,
    String? avatar,
  }) async {
    final updated = await authService.updateProfile(
      fullName: fullName,
      phone: phone,
      avatar: avatar,
    );
    if (updated != null) {
      _user = updated;
      notifyListeners();
    }
    return updated;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final email = _user?.email ?? '';
    if (email.isEmpty) {
      throw const ApiException('Please sign in again to update password.');
    }
    final tokens = await firebaseAuth.changePassword(
      email: email,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    apiClient.authToken = tokens.idToken;
    _refreshToken = tokens.refreshToken;
    await _prefs?.setString(_kIdTokenKey, tokens.idToken);
    await _prefs?.setString(_kRefreshTokenKey, tokens.refreshToken);
    await authService.reportAudit('PASSWORD_CHANGED', 'Updated password via Mobile App');
  }

  Future<void> saveNewAddress(SavedAddress address) async {
    final created = await authService.createAddress(address);
    final refreshed = await authService.getMe();
    if (refreshed != null) {
      _user = refreshed;
    } else if (created != null && _user != null) {
      final updated = _user!.savedAddresses
          .map((a) => created.isDefault ? a.copyWith(isDefault: false) : a)
          .toList()
        ..removeWhere((a) => a.id.isNotEmpty && a.id == created.id);
      if (created.isDefault) {
        updated.insert(0, created);
      } else {
        updated.add(created);
      }
      _user = _user!.copyWith(savedAddresses: updated);
    }
    final preferred = _resolveServerDefaultAddress(_user) ?? created;
    if (preferred != null) {
      await _writeLocalSavedAddress(preferred, pendingSync: false);
    }
    notifyListeners();
  }

  Future<bool> persistCheckoutAddress(
    SavedAddress address, {
    required bool saveToAccount,
  }) async {
    final normalized = address.copyWith(isDefault: true);
    if (!saveToAccount) {
      return true;
    }

    await _writeLocalSavedAddress(normalized, pendingSync: false);
    notifyListeners();

    if (!isAuthenticated) {
      return true;
    }

    try {
      final existing = _user?.savedAddresses ?? const <SavedAddress>[];
      SavedAddress? match;
      for (final candidate in existing) {
        if (_addressesMatch(candidate, normalized)) {
          match = candidate;
          break;
        }
      }

      if (match != null) {
        if (!match.isDefault && match.id.isNotEmpty) {
          await setDefaultAddress(match.id);
        } else {
          await _writeLocalSavedAddress(match, pendingSync: false);
          notifyListeners();
        }
        return true;
      }

      await saveNewAddress(normalized);
      return true;
    } on ApiException catch (e) {
      if (e.code == 'ADDRESS_LIMIT_EXCEEDED' && (_user?.savedAddresses.isNotEmpty ?? false)) {
        try {
          final replaceTarget = _user!.savedAddresses.firstWhere(
            (a) => !a.isDefault,
            orElse: () => _user!.savedAddresses.last,
          );
          final updated = await authService.updateAddress(replaceTarget.id, normalized);
          final refreshed = await authService.getMe();
          if (refreshed != null) {
            _user = refreshed;
          } else if (updated != null && _user != null) {
            final next = _user!.savedAddresses
                .map((a) => a.id == updated.id ? updated : a.copyWith(isDefault: false))
                .toList();
            _user = _user!.copyWith(savedAddresses: next);
          }
          await _writeLocalSavedAddress(
            _resolveServerDefaultAddress(_user) ?? updated ?? normalized,
            pendingSync: false,
          );
          notifyListeners();
          return true;
        } catch (_) {}
      }
      await _writeLocalSavedAddress(normalized, pendingSync: true);
      notifyListeners();
      return false;
    } catch (_) {
      await _writeLocalSavedAddress(normalized, pendingSync: true);
      notifyListeners();
      return false;
    }
  }

  Future<void> setDefaultAddress(String addressId) async {
    await authService.setDefaultAddress(addressId);
    final refreshed = await authService.getMe();
    if (refreshed != null) {
      _user = refreshed;
    } else if (_user != null) {
      final next = _user!.savedAddresses
          .map((a) => a.copyWith(isDefault: a.id == addressId))
          .toList();
      _user = _user!.copyWith(savedAddresses: next);
    }
    final preferred = _resolveServerDefaultAddress(_user);
    if (preferred != null) {
      await _writeLocalSavedAddress(preferred, pendingSync: false);
    }
    notifyListeners();
  }

  Future<void> deleteAddress(String addressId) async {
    await authService.deleteAddress(addressId);
    final refreshed = await authService.getMe();
    if (refreshed != null) {
      _user = refreshed;
    } else if (_user != null) {
      final next = _user!.savedAddresses.where((a) => a.id != addressId).toList();
      _user = _user!.copyWith(savedAddresses: next);
    }
    final preferred = _resolveServerDefaultAddress(_user);
    await _writeLocalSavedAddress(preferred, pendingSync: false);
    notifyListeners();
  }

  Future<void> setStored2faToken(String? token) async {
    apiClient.user2faToken = token;
    if (token != null && token.isNotEmpty) {
      await _prefs?.setString(_k2faTokenKey, token);
    } else {
      await _prefs?.remove(_k2faTokenKey);
    }
  }

  // Orders & Reviews
  Future<void> refreshOrders() async {
    if (!isAuthenticated) return;
    _ordersLoading = true;
    notifyListeners();
    try {
      _orders = await orderService.fetchMyOrders();
    } catch (_) {
      // Keep existing orders
    } finally {
      _ordersLoading = false;
      notifyListeners();
    }
  }

  void cacheOrder(OrderModel order) {
    _orders.removeWhere((o) => o.id == order.id);
    _orders.insert(0, order);
    notifyListeners();
  }

  Future<void> markReviewHelpful(String productId, String reviewId) async {
    await catalogService.markReviewHelpful(productId, reviewId);
    _helpfulVoted.add(reviewId);
    await _prefs?.setStringList(_kHelpfulKey, _helpfulVoted.toList());
    notifyListeners();
  }
}
