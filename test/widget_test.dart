import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:techtonic_mobile/app.dart';
import 'package:techtonic_mobile/screens/account/about_screen.dart';
import 'package:techtonic_mobile/screens/auth/auth_screen.dart';
import 'package:techtonic_mobile/screens/main_shell.dart';
import 'package:techtonic_mobile/screens/orders/order_tracking_screen.dart';
import 'package:techtonic_mobile/screens/product/product_detail_screen.dart';
import 'package:techtonic_mobile/screens/splash/splash_screen.dart';
import 'package:techtonic_mobile/core/utils/cambodia_locations.dart';
import 'package:techtonic_mobile/core/utils/formatters.dart';
import 'package:techtonic_mobile/core/utils/validators.dart';
import 'package:techtonic_mobile/models/category.dart';
import 'package:techtonic_mobile/models/khqr_session.dart';
import 'package:techtonic_mobile/models/order.dart';
import 'package:techtonic_mobile/models/product.dart';
import 'package:techtonic_mobile/models/user_profile.dart';
import 'package:techtonic_mobile/screens/checkout/checkout_screen.dart';
import 'package:techtonic_mobile/services/api_client.dart';
import 'package:techtonic_mobile/services/firebase_auth_rest.dart';
import 'package:techtonic_mobile/state/app_state.dart';
import 'package:techtonic_mobile/widgets/brand_header.dart';
import 'package:techtonic_mobile/widgets/khqr_standee_card.dart';
import 'package:techtonic_mobile/widgets/notifications_sheet.dart';

Future<StoreState> _createMockStore() async {
  SharedPreferences.setMockInitialValues({});

  http.Response jsonOk(Map<String, dynamic> data) {
    return http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  final mockProducts = [
    {
      'id': 'prod-001',
      'name': 'TechTonic ANC Pro Headphones Reference Edition',
      'tagline': '40mm Beryllium Studio Headphones',
      'description': 'Studio noise cancelling headphones with 45h battery.',
      'price': 149.0,
      'originalPrice': 179.0,
      'badge': 'Best Seller',
      'stock': 10,
      'rating': 4.9,
      'reviewsCount': 24,
      'category': 'audio',
      'categoryId': 'audio',
      'categoryName': 'Audio & Acoustics',
      'image': '/images/products/prod-001-main.png',
      'isFeatured': true,
      'isBestSeller': true,
      'specs': {'Driver': '40mm Beryllium', 'Battery': '45 Hours'},
      'inBox': ['Headphones', 'USB-C Cable', 'Carry Case'],
      'variants': [
        {
          'id': 'v1',
          'name': 'Matte Black',
          'colorHex': '#18181b',
          'image': '/images/products/prod-001-main.png',
          'inStock': true,
        },
        {
          'id': 'v2',
          'name': 'Titanium Silver',
          'colorHex': '#94a3b8',
          'image': '/images/products/prod-001-main.png',
          'inStock': true,
        },
      ],
    },
    {
      'id': 'prod-002',
      'name': 'TechTonic Pulse Smartwatch V2 Titanium',
      'tagline': 'AMOLED LTPO 1.43" Health & GPS',
      'description': 'Sapphire crystal AMOLED fitness smartwatch.',
      'price': 129.0,
      'originalPrice': 149.0,
      'badge': 'New Gen',
      'stock': 15,
      'rating': 4.8,
      'reviewsCount': 18,
      'category': 'wearables',
      'categoryId': 'wearables',
      'categoryName': 'Smart Wearables',
      'image': '/images/products/prod-001-main.png',
      'isFeatured': true,
      'variants': [
        {
          'id': 'v3',
          'name': 'Obsidian',
          'colorHex': '#0f172a',
          'image': '/images/products/prod-001-main.png',
          'inStock': true,
        }
      ],
    },
    {
      'id': 'prod-003',
      'name': 'TechTonic Pro 75% CNC Mechanical Keyboard',
      'tagline': 'Gasket Mount Hot-Swap Wireless',
      'description': 'CNC anodized aluminum 75% mechanical keyboard.',
      'price': 119.0,
      'originalPrice': 139.0,
      'badge': 'Top Choice',
      'stock': 8,
      'rating': 4.9,
      'reviewsCount': 31,
      'category': 'peripherals',
      'categoryId': 'peripherals',
      'categoryName': 'Workspace Peripherals',
      'image': '/images/products/prod-001-main.png',
      'isFeatured': true,
      'isBestSeller': true,
      'variants': [
        {
          'id': 'v4',
          'name': 'Carbon Slate',
          'colorHex': '#334155',
          'image': '/images/products/prod-001-main.png',
          'inStock': true,
        }
      ],
    },
    {
      'id': 'prod-004',
      'name': 'TechTonic 100W GaN III Fast Charger 4-Port',
      'tagline': 'PD 3.1 PPS Travel Brick',
      'description': 'Compact 4-port USB-C GaN laptop & tablet charger.',
      'price': 45.0,
      'originalPrice': 54.0,
      'badge': 'GaN III',
      'stock': 30,
      'rating': 4.7,
      'reviewsCount': 42,
      'category': 'power',
      'categoryId': 'power',
      'categoryName': 'Power & Mobile',
      'image': '/images/products/prod-001-main.png',
      'isFeatured': true,
      'isBestSeller': true,
      'variants': [
        {
          'id': 'v5',
          'name': 'Graphite',
          'colorHex': '#1e293b',
          'image': '/images/products/prod-001-main.png',
          'inStock': true,
        }
      ],
    },
  ];

  final serverAddresses = <Map<String, dynamic>>[];

  final mockHttp = MockClient((request) async {
    final path = request.url.path;
    if (request.url.host.contains('identitytoolkit.googleapis.com') &&
        path.contains('accounts:signInWithIdp')) {
      return jsonOk({
        'localId': 'uid-google-1',
        'email': 'google.user@gmail.com',
        'displayName': 'Google Tester',
        'idToken': 'mock-firebase-id-token',
        'refreshToken': 'mock-firebase-refresh-token',
      });
    }
    if (path.endsWith('/auth/2fa/status')) {
      return jsonOk({
        'success': true,
        'data': {'enabled': false, 'verified': true},
      });
    }
    if (path.endsWith('/auth/me')) {
      return jsonOk({
        'success': true,
        'data': {
          'id': 'uid-google-1',
          'uid': 'uid-google-1',
          'email': 'google.user@gmail.com',
          'fullName': 'Google Tester',
          'role': 'customer',
          'preferredLanguage': 'en',
          'savedAddresses': serverAddresses,
        },
      });
    }
    if (path.endsWith('/addresses') && request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final shouldDefault = body['isDefault'] == true || serverAddresses.isEmpty;
      if (shouldDefault) {
        for (final existing in serverAddresses) {
          existing['isDefault'] = false;
        }
      }
      final created = <String, dynamic>{
        'id': 'addr-${serverAddresses.length + 1}',
        'title': body['title'] ?? 'Delivery Address',
        'isDefault': shouldDefault,
        'fullName': body['fullName'] ?? '',
        'phone': body['phone'] ?? '',
        'address': body['address'] ?? '',
        'city': body['city'] ?? '',
        'province': body['province'] ?? 'Phnom Penh',
        'postalCode': body['postalCode'] ?? '12000',
      };
      serverAddresses.insert(0, created);
      return jsonOk({'success': true, 'data': created});
    }
    if (path.contains('/addresses/') && request.method == 'PUT') {
      final addrId = path.split('/').last;
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      Map<String, dynamic>? updated;
      for (final item in serverAddresses) {
        if (item['id'] == addrId) {
          item.addAll(body);
          updated = item;
        } else if (body['isDefault'] == true) {
          item['isDefault'] = false;
        }
      }
      return jsonOk({'success': true, 'data': updated ?? {}});
    }
    if (path.endsWith('/payment/khqr/initiate') && request.method == 'POST') {
      return jsonOk({
        'success': true,
        'data': {
          'transactionId': 'tx-mock-001',
          'md5Hash': 'md5-mock-001',
          'billNumber': 'INV-MOCK-001',
          'khqrString': '00020101021229160012testmerchant5802KH6304ABCD',
          'bakongAccountId': 'seng_koemnan@bkrt',
          'merchantName': 'TechTonic Store',
          'amount': 149.0,
          'expectedTotalUsd': 149.0,
          'shippingFee': 0.0,
          'currency': 'USD',
          'status': 'PENDING',
          'expiresAt': DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
          'deeplink': 'https://bakong-deeplink.nbc.gov.kh/bakong/mocklink',
          'abaScheme': 'abamobilebank://ababank.com?type=payway&qrcode=test',
          'abaAndroidIntent': 'intent://ababank.com?type=payway&qrcode=test#Intent;scheme=abamobilebank;package=com.paygo24.ibank;end',
          'bakongAndroidIntent': 'intent://bakong-deeplink.nbc.gov.kh/bakong/mocklink#Intent;scheme=https;package=jp.co.soramitsu.bakong;end',
        },
      });
    }
    if (path.endsWith('/payment/khqr/verify') && request.method == 'POST') {
      return jsonOk({
        'success': true,
        'paid': false,
        'status': 'PENDING',
      });
    }
    if (path.endsWith('/auth/audit')) {
      return jsonOk({'success': true, 'data': {}});
    }
    if (path.endsWith('/orders/ORD-LIVE-1')) {
      return jsonOk({
        'success': true,
        'data': {
          'id': 'ORD-LIVE-1',
          'createdAt': '2026-12-11T10:00:00Z',
          'status': 'Delivered',
          'stepIndex': 4,
          'paymentMethod': 'KHQR Bakong',
          'paymentStatus': 'PAID',
          'subtotal': 0.03,
          'shippingFee': 0.0,
          'discount': 0.0,
          'total': 0.03,
          'shippingAddress': {
            'fullName': 'Sok Dara',
            'phone': '012345678',
            'address': 'St 271',
            'city': 'Toul Kork',
            'province': 'Phnom Penh',
          },
          'items': [
            {
              'id': 'prod-001',
              'name': 'TechTonic ANC Pro Headphones',
              'variant': 'Stealth Matte Black',
              'price': 0.03,
              'quantity': 1,
              'lineTotal': 0.03,
              'image': '/images/products/prod-001-main.png',
            }
          ],
          'tracking': {
            'courier': 'Vireak Buntham Express (VET)',
            'trackingCode': 'TT-LIVE01',
            'estimatedDelivery': '1 - 2 Business Days',
            'driverName': 'Dara',
            'driverPhone': '012888999',
            'events': [
              {
                'status': 'Delivered',
                'location': 'Phnom Penh',
                'note': 'Updated via Telegram',
                'timestamp': '2026-12-11T10:08:00Z',
              }
            ],
          },
        },
      });
    }
    if (path.endsWith('/orders')) {
      return jsonOk({'success': true, 'data': []});
    }
    if (path.endsWith('/health')) {
      return jsonOk({'status': 'online'});
    }
    if (path.endsWith('/categories')) {
      return jsonOk({
        'success': true,
        'data': [
          {
            'id': 'audio',
            'name': 'Audio & Acoustics',
            'slug': 'audio',
            'badge': 'Popular',
            'image': '/images/products/prod-001-main.png',
            'itemCount': 7,
            'sortOrder': 1,
            'subcategories': [],
          },
          {
            'id': 'wearables',
            'name': 'Smart Wearables',
            'slug': 'wearables',
            'badge': 'Trending',
            'image': '/images/products/prod-001-main.png',
            'itemCount': 9,
            'sortOrder': 2,
            'subcategories': [],
          },
          {
            'id': 'peripherals',
            'name': 'Workspace Peripherals',
            'slug': 'peripherals',
            'badge': 'Hot',
            'image': '/images/products/prod-001-main.png',
            'itemCount': 10,
            'sortOrder': 3,
            'subcategories': [],
          },
          {
            'id': 'power',
            'name': 'Power & Mobile',
            'slug': 'power',
            'badge': 'Essential',
            'image': '/images/products/prod-001-main.png',
            'itemCount': 9,
            'sortOrder': 4,
            'subcategories': [],
          },
        ],
      });
    }
    if (path.endsWith('/products')) {
      return jsonOk({
        'success': true,
        'data': mockProducts,
        'pagination': {'page': 1, 'limit': 100, 'total': mockProducts.length, 'totalPages': 1},
      });
    }
    if (path.contains('/products/prod-')) {
      final id = path.split('/').last;
      final item = mockProducts.firstWhere((p) => p['id'] == id, orElse: () => mockProducts.first);
      return jsonOk({'success': true, 'data': item});
    }
    if (path.endsWith('/shipping-rates')) {
      return jsonOk({
        'success': true,
        'data': {
          'freeShippingThreshold': 100,
          'partners': [
            {
              'id': 'vireak_buntham',
              'name': 'Vireak Buntham Express (VET)',
              'khmerName': 'វីរៈ ប៊ុនថាំ',
              'badge': 'All 25 Provinces',
              'badgeKm': '២៥ ខេត្ត-ក្រុង',
              'eta': '1 - 2 Business Days',
              'etaKm': '១ - ២ ថ្ងៃ',
              'fee': 0,
              'enabled': true,
              'website': 'https://vireakbuntham.com/',
            }
          ],
        },
      });
    }
    if (path.endsWith('/promos/active')) {
      return jsonOk({
        'success': true,
        'data': [
          {'code': 'TECH10', 'type': 'fixed', 'value': 10, 'minSubtotal': 0, 'description': '\$10 off'},
        ],
      });
    }
    return jsonOk({'success': true, 'data': {}});
  });

  final store = StoreState(
    customApiClient: ApiClient(httpClient: mockHttp),
    customFirebaseAuth: FirebaseAuthRestService(httpClient: mockHttp),
    customGoogleTokenFetcher: () async => (
      idToken: 'mock-google-id-token',
      accessToken: 'mock-google-access-token',
      displayName: 'Google Tester',
      photoUrl: null,
    ),
  );
  await store.init();
  return store;
}

Future<void> _verifyAllTabsAtViewport(
  WidgetTester tester,
  Size viewportSize, {
  required bool expectNavigationRail,
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;

  final store = await _createMockStore();
  expect(store.catalogError, isNull);
  expect(store.categories.length, 4);
  expect(store.products.length, 4);

  await tester.pumpWidget(TechTonicApp(storeState: store));
  await tester.pumpAndSettle();

  if (expectNavigationRail) {
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  } else {
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  }

  expect(find.text('Use code TECH10 at checkout'), findsOneWidget);

  // Scroll down Home tab to inspect Featured Hardware & Perks
  final targetProductTitle = find.text('TechTonic ANC Pro Headphones Reference Edition').first;
  await tester.scrollUntilVisible(
    targetProductTitle,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  expect(find.text('TechTonic ANC Pro Headphones Reference Edition'), findsWidgets);

  // Add item via quick-add button
  await tester.tap(find.byKey(const ValueKey('quick_add_prod-001')).first);
  await tester.pumpAndSettle();
  expect(store.cartCount, 1);

  // Open Product Detail by tapping product title
  await tester.tap(targetProductTitle);
  await tester.pumpAndSettle();
  expect(find.byType(ProductDetailScreen), findsOneWidget);
  expect(find.text('Add to Cart'), findsOneWidget);

  final detailScrollable = find.descendant(
    of: find.byType(ProductDetailScreen),
    matching: find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ),
  ).first;
  await tester.scrollUntilVisible(
    find.text('Hardware Specifications'),
    250,
    scrollable: detailScrollable,
  );
  await tester.pumpAndSettle();
  expect(find.text('Hardware Specifications'), findsOneWidget);

  await tester.scrollUntilVisible(
    find.text('Customer Reviews'),
    250,
    scrollable: detailScrollable,
  );
  await tester.pumpAndSettle();
  expect(find.text('Customer Reviews'), findsOneWidget);

  // Return to MainShell
  await tester.pageBack();
  await tester.pumpAndSettle();

  final navFinder = find.byType(expectNavigationRail ? NavigationRail : NavigationBar);

  // Verify hamburger menu button is removed and brand logo is rendered
  expect(find.byIcon(Icons.menu_rounded), findsNothing);

  // Switch to Shop tab
  await tester.tap(find.descendant(of: navFinder, matching: find.text('Shop')));
  await tester.pumpAndSettle();
  expect(find.text('4 products'), findsOneWidget);
  expect(find.byIcon(Icons.menu_rounded), findsNothing);

  // Switch to Cart tab and inspect items + totals
  await tester.tap(find.descendant(of: navFinder, matching: find.text('Cart')));
  await tester.pumpAndSettle();
  expect(find.text('Order Summary'), findsOneWidget);
  expect(find.textContaining('Proceed to Checkout'), findsOneWidget);

  // Switch to Account tab
  await tester.tap(find.descendant(of: navFinder, matching: find.text('Account')));
  await tester.pumpAndSettle();
  expect(find.text('Sign in to TechTonic'), findsOneWidget);
  expect(find.byIcon(Icons.menu_rounded), findsNothing);

  // Switch to Khmer UI and re-verify key tabs with zero overflow
  await store.setLanguage('km');
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: navFinder, matching: find.text('ទំព័រដើម')));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: navFinder, matching: find.text('ហាង')));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: navFinder, matching: find.text('កន្ត្រក')));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: navFinder, matching: find.text('គណនី')));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  test('AppFormatters formats USD, KHR, Firestore timestamps, and image URLs', () {
    expect(AppFormatters.formatUsd(199), '\$199.00');
    expect(AppFormatters.formatKhr(10), '41,000 ៛');
    expect(
      AppFormatters.resolveImageUrl('/images/products/prod-001-main.png'),
      'https://sengkoemnan6749-source.github.io/E-commerce/images/products/prod-001-main.png',
    );
    final dt = AppFormatters.parseDate({'_seconds': 1794998796, '_nanoseconds': 0});
    expect(dt, isNotNull);
  });

  test('AppValidators enforces @gmail.com anti-alias, Cambodia phone, and password rules', () {
    expect(AppValidators.validateRegistrationGmail('sara.meng@gmail.com').valid, isTrue);
    expect(AppValidators.validateRegistrationGmail('sara+test@gmail.com').valid, isFalse);
    expect(AppValidators.validateRegistrationGmail('sara@yahoo.com').valid, isFalse);

    expect(AppValidators.isValidCambodiaPhone('012 345 678'), isTrue);
    expect(AppValidators.isValidCambodiaPhone('+85598765432'), isTrue);
    expect(AppValidators.isValidCambodiaPhone('12345'), isFalse);

    expect(
      AppValidators.evaluatePassword('Strong#2026!', email: 'sara@gmail.com', fullName: 'Sara Meng').isValid,
      isTrue,
    );
    expect(
      AppValidators.evaluatePassword('password123', email: 'sara@gmail.com', fullName: 'Sara Meng').isValid,
      isFalse,
    );
  });

  test('CambodiaLocations resolves Phnom Penh Khans & provincial destinations', () {
    final dest = CambodiaLocations.resolveDestination(
      address: 'St 310, BKK1',
      city: 'Phnom Penh',
      province: 'Phnom Penh',
    );
    expect(dest.label, contains('BKK1'));
    final waypoints = CambodiaLocations.buildRouteWaypoints(dest.coord);
    expect(waypoints.length, 8);
  });

  test('ProductModel & CategoryModel parse backend JSON payloads cleanly', () {
    final cat = CategoryModel.fromJson({
      'id': 'audio',
      'name': 'Audio & Acoustics',
      'slug': 'audio',
      'badge': 'Popular',
      'image': '/images/products/prod-001-main.png',
      'itemCount': 7,
      'sortOrder': 1,
      'subcategories': [
        {'name': 'Wireless Earbuds', 'slug': 'wireless-earbuds'},
      ],
    });
    expect(cat.id, 'audio');
    expect(cat.subcategories.first.slug, 'wireless-earbuds');

    final prod = ProductModel.fromJson({
      'id': 'prod-001',
      'name': 'TechTonic ANC Pro',
      'price': 149.99,
      'originalPrice': 199.99,
      'stock': 12,
      'rating': 4.9,
      'reviewsCount': 24,
      'category': 'audio',
      'categoryName': 'Audio & Acoustics',
      'image': '/images/products/prod-001-main.png',
      'variants': [
        {
          'id': 'v1',
          'name': 'Stealth Matte Black',
          'colorHex': '#18181b',
          'image': '/images/products/prod-001-main.png',
          'inStock': true,
        }
      ],
      'isFeatured': true,
    });
    expect(prod.discountPercent, 25);
    expect(prod.variants.first.name, 'Stealth Matte Black');
  });

  testWidgets('All tabs & product detail render cleanly on Phone (390x844)', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _verifyAllTabsAtViewport(tester, const Size(390, 844), expectNavigationRail: false);
  });

  testWidgets('All tabs & product detail render cleanly on Tablet Portrait (800x1280)', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _verifyAllTabsAtViewport(tester, const Size(800, 1280), expectNavigationRail: false);
  });

  testWidgets('All tabs & product detail render cleanly on Tablet Landscape (1280x800)', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _verifyAllTabsAtViewport(tester, const Size(1280, 800), expectNavigationRail: true);
  });

  testWidgets('AuthScreen renders Sign In, Create Account & Continue with Google cleanly', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = await _createMockStore();
    for (final size in [const Size(390, 844), const Size(800, 1280)]) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;

      await tester.pumpWidget(
        ChangeNotifierProvider<StoreState>.value(
          value: store,
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => AuthScreen(key: ValueKey(size), initialSignUp: true),
                        ),
                      );
                    },
                    child: const Text('Open Auth'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Auth'));
      await tester.pumpAndSettle();

      expect(find.text('Create an account'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(TechTonicBrandLogo), findsNothing);

      await tester.tap(find.text('Sign In').first);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(TechTonicBrandLogo), findsNothing);

      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(store.isAuthenticated, isTrue);
      expect(store.user?.email, 'google.user@gmail.com');
      expect(find.text('Open Auth'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await store.logout();
    }
  });

  testWidgets('KhqrStandeeCard renders ABA, Bakong & ACLEDA banking buttons cleanly', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final session = KhqrSession(
      transactionId: 'tx-khqr-1',
      md5Hash: 'abc123md5',
      billNumber: 'ORD-2026-001',
      khqrString: '00020101021229160012testmerchant5802KH6304ABCD',
      bakongAccountId: 'seng_koemnan@bkrt',
      merchantName: 'TechTonic Store',
      amount: 19.99,
      expectedTotalUsd: 19.99,
      shippingFee: 0,
      currency: 'USD',
      status: 'PENDING',
      expiresAt: DateTime.now().add(const Duration(minutes: 4)).toIso8601String(),
      liveVerificationEnabled: true,
      telegramVerificationEnabled: false,
    );

    for (final size in [const Size(390, 844), const Size(800, 1280)]) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: KhqrStandeeCard(
                session: session,
                loading: false,
                error: null,
                currency: 'USD',
                totalUsd: 19.99,
                paidConfirmed: false,
                language: 'en',
                onCurrencyChanged: (_) {},
                onRefresh: () {},
                onManualVerify: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Copy QR'), findsNothing);
      expect(find.text('Verify Payment'), findsNothing);
      expect(find.text('New QR'), findsOneWidget);
      expect(find.text('Pay with ABA Mobile'), findsOneWidget);
      expect(find.text('Open Bakong App'), findsOneWidget);
      expect(find.text('Open ACLEDA Mobile'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('OrderTrackingScreen auto-refreshes live Delivered status & TaxInvoiceSheet has Download Invoice', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);

    final store = await _createMockStore();
    final staleOrder = OrderModel.fromJson({
      'id': 'ORD-LIVE-1',
      'createdAt': '2026-12-11T10:00:00Z',
      'status': 'Confirmed',
      'stepIndex': 0,
      'paymentMethod': 'KHQR Bakong',
      'paymentStatus': 'PAID',
      'subtotal': 0.03,
      'shippingFee': 0.0,
      'discount': 0.0,
      'total': 0.03,
      'shippingAddress': {
        'fullName': 'Sok Dara',
        'phone': '012345678',
        'address': 'St 271',
        'city': 'Toul Kork',
        'province': 'Phnom Penh',
      },
      'items': [
        {
          'id': 'prod-001',
          'name': 'TechTonic ANC Pro Headphones',
          'variant': 'Stealth Matte Black',
          'price': 0.03,
          'quantity': 1,
          'lineTotal': 0.03,
          'image': '/images/products/prod-001-main.png',
        }
      ],
      'tracking': {
        'courier': 'Vireak Buntham Express (VET)',
        'trackingCode': 'TT-LIVE01',
        'estimatedDelivery': '1 - 2 Business Days',
        'driverName': 'Dara',
        'driverPhone': '012888999',
        'events': [],
      },
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<StoreState>.value(
        value: store,
        child: MaterialApp(
          home: OrderTrackingScreen(initialOrder: staleOrder),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Auto-refreshed from /orders/ORD-LIVE-1 -> status updated from Confirmed to Delivered
    expect(find.text('Delivered'), findsWidgets);

    // Open TaxInvoiceSheet and verify Download Invoice action exists cleanly
    await tester.ensureVisible(find.text('Invoice'));
    await tester.tap(find.text('Invoice'));
    await tester.pumpAndSettle();
    expect(find.text('Download Invoice'), findsOneWidget);
    expect(find.byIcon(Icons.download_rounded), findsWidgets);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Scroll to Shipment Activity to confirm server event was fetched and built
    await tester.scrollUntilVisible(
      find.text('Updated via Telegram'),
      250,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ).first,
    );
    expect(find.text('Updated via Telegram'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AboutScreen & LanguageFlagPill render cleanly on Phone & Tablet', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = await _createMockStore();
    for (final size in [const Size(390, 844), const Size(800, 1280)]) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;

      await tester.pumpWidget(
        ChangeNotifierProvider<StoreState>.value(
          value: store,
          child: MaterialApp(
            home: AboutScreen(key: ValueKey(size)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Why Choose TechTonic'), findsOneWidget);
      expect(find.text('Flagship Experience Center'), findsOneWidget);
      expect(find.text('Configure API Endpoint'), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);

      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('KH'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await store.setLanguage('en');
    }
  });

  testWidgets('SplashScreen animates cleanly & HomeScreen navbar stays pinned on scroll', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);

    final store = await _createMockStore();
    await tester.pumpWidget(
      ChangeNotifierProvider<StoreState>.value(
        value: store,
        child: const MaterialApp(
          home: SplashScreen(minDisplayDuration: Duration(milliseconds: 120)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('STORE'), findsOneWidget);
    expect(find.text('NBC Bakong KHQR · Phnom Penh'), findsNothing);
    expect(find.text('Engineered for the Modern Digital Lifestyle'), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);

    // Scroll Home feed down and confirm pinned TechTonicBrandLogo remains visible
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.byType(TechTonicBrandLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bell button opens NotificationsSheet showing promos without overflow', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);

    final store = await _createMockStore();
    await tester.pumpWidget(TechTonicApp(storeState: store, showSplash: false));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_none_rounded).first);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsSheet), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('TECH10'), findsOneWidget);
    expect(find.text('Lookup Order by ID'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Splash uses store logo only (no orange lightning bag) & shows only on first launch', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);

    final store = await _createMockStore();
    await tester.pumpWidget(
      ChangeNotifierProvider<StoreState>.value(
        value: store,
        child: const MaterialApp(
          home: SplashScreen(minDisplayDuration: Duration(milliseconds: 120)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));

    final assetImages = tester
        .widgetList<Image>(find.byType(Image))
        .map((w) => w.image)
        .whereType<AssetImage>()
        .map((a) => a.assetName)
        .toList();
    expect(assetImages.any((p) => p.contains('app_launcher_icon')), isFalse);
    expect(assetImages.any((p) => p.contains('techtonic-crest')), isTrue);
    expect(assetImages.any((p) => p.contains('techtonic-script-orange')), isTrue);
    expect(find.text('STORE'), findsOneWidget);
    expect(find.text('NBC Bakong KHQR · Phnom Penh'), findsNothing);
    expect(find.text('Engineered for the Modern Digital Lifestyle'), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Verify first-launch gate skips SplashScreen on subsequent launches
    SharedPreferences.setMockInitialValues({StoreState.kHasSeenSplashKey: true});
    final prefs = await SharedPreferences.getInstance();
    final hasSeenSplash = prefs.getBool(StoreState.kHasSeenSplashKey) ?? false;
    await store.initLocal(prefs: prefs);
    await tester.pumpWidget(TechTonicApp(storeState: store, showSplash: !hasSeenSplash));
    await tester.pumpAndSettle();

    expect(hasSeenSplash, isTrue);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Checkout saves shipping address when checked & auto-prefills on subsequent checkout', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);

    final store = await _createMockStore();
    store.addToCart(store.products.first);

    await tester.pumpWidget(
      ChangeNotifierProvider<StoreState>.value(
        value: store,
        child: const MaterialApp(home: CheckoutScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Full Name *'), 'Seng Koemnan');
    await tester.enterText(find.widgetWithText(TextFormField, 'Cambodia Phone *'), '012 345 678');
    await tester.enterText(find.widgetWithText(TextFormField, 'Street Address *'), 'St 271, Building 88');
    await tester.enterText(find.widgetWithText(TextFormField, 'City / Khan *'), 'Toul Kork');

    final saveBox = find.widgetWithText(CheckboxListTile, 'Save to my address book');
    await tester.ensureVisible(saveBox);
    await tester.tap(saveBox);
    await tester.pumpAndSettle();

    final continueBtn = find.textContaining('Continue to Payment');
    await tester.ensureVisible(continueBtn);
    await tester.tap(continueBtn);
    await tester.pumpAndSettle();

    // Address persisted immediately into SharedPreferences and StoreState
    expect(store.preferredCheckoutAddress, isNotNull);
    expect(store.preferredCheckoutAddress!.fullName, 'Seng Koemnan');
    expect(store.preferredCheckoutAddress!.address, 'St 271, Building 88');
    expect(find.text('Pay with ABA Mobile'), findsOneWidget);
    expect(find.text('Open Bakong App'), findsOneWidget);

    // Simulate closing and reopening the app / CheckoutScreen from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final restartedStore = StoreState();
    await restartedStore.initLocal(prefs: prefs);
    restartedStore.addToCart(store.products.first);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      ChangeNotifierProvider<StoreState>.value(
        value: restartedStore,
        child: const MaterialApp(
          home: CheckoutScreen(key: ValueKey('restarted-checkout')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Full Name *')).controller?.text,
      'Seng Koemnan',
    );
    expect(
      tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Cambodia Phone *')).controller?.text,
      '012 345 678',
    );
    expect(
      tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Street Address *')).controller?.text,
      'St 271, Building 88',
    );
    expect(
      tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'City / Khan *')).controller?.text,
      'Toul Kork',
    );
    expect(tester.takeException(), isNull);
  });

  test('KhqrSession parses bakongAndroidIntent and persistCheckoutAddress syncs signed-in default address', () async {
    final session = KhqrSession.fromJson({
      'transactionId': 'tx-99',
      'md5Hash': 'md5-99',
      'billNumber': 'ORD-99',
      'khqrString': '000201010212',
      'bakongAccountId': 'seng_koemnan@bkrt',
      'merchantName': 'TechTonic Store',
      'amount': 25.0,
      'currency': 'USD',
      'status': 'PENDING',
      'expiresAt': '2026-12-12T12:00:00Z',
      'deeplink': 'https://bakong-deeplink.nbc.gov.kh/bakong/abc',
      'abaAndroidIntent': 'intent://ababank.com#Intent;scheme=abamobilebank;package=com.paygo24.ibank;end',
      'bakongAndroidIntent': 'intent://bakong-deeplink.nbc.gov.kh/bakong/abc#Intent;scheme=https;package=jp.co.soramitsu.bakong;end',
    });
    expect(session.abaAndroidIntent, contains('com.paygo24.ibank'));
    expect(session.bakongAndroidIntent, contains('jp.co.soramitsu.bakong'));

    final store = await _createMockStore();
    final loginRes = await store.loginWithGoogle();
    expect(loginRes.success, isTrue);
    expect(store.isAuthenticated, isTrue);

    final ok = await store.persistCheckoutAddress(
      const SavedAddress(
        id: '',
        title: 'Delivery Address',
        isDefault: true,
        fullName: 'Sokha Chan',
        phone: '015 999 888',
        address: 'No 12, Street 51',
        city: 'Daun Penh',
        province: 'Phnom Penh',
        postalCode: '12000',
      ),
      saveToAccount: true,
    );
    expect(ok, isTrue);
    expect(store.user?.savedAddresses, hasLength(1));
    expect(store.user?.savedAddresses.first.isDefault, isTrue);
    expect(store.preferredCheckoutAddress?.fullName, 'Sokha Chan');
  });
}
