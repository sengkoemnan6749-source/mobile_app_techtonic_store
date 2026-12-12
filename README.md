# TechTonic Store Mobile App

**Engineered for the Modern Digital Lifestyle** — Official cross-platform Flutter e-commerce mobile application for **TechTonic Store** (Phnom Penh, Cambodia), powered by the TechTonic Express + Firestore REST API, Firebase Authentication, and Cambodia **NBC Bakong KHQR** payments.

---

## Features

- **Storefront & Hero Carousel (`HomeScreen`)**
  - Pinned Royal Navy navigation bar with brand identity, US/Cambodia flag language switcher (`EN` / `KM`), live **Notifications** popup sheet, and shopping cart badge.
  - Auto-sliding promotional hero banner (4-second interval) with active promo highlights and quick category shortcuts.
- **Catalog, Search & Filters (`ShopScreen` & `ProductDetailScreen`)**
  - Live product catalog, category/subcategory filtering, keyword search, price & discount badges, and variant selection (colors, stock status, dual USD / KHR pricing).
- **Cart & Checkout (`CartScreen` & `CheckoutScreen`)**
  - Quantity updates, promo code validation, and Cambodia delivery destination selection (Phnom Penh Khans & provinces).
  - **Bakong KHQR Standee** supporting **USD (`$`)** and **KHR (`៛`)** with countdown timer, automatic background payment polling, **Pay with ABA Mobile** direct payment launch, and **Bakong App** / **ACLEDA Mobile** launch with automatic KHQR image saving to Gallery (`Pictures/TechTonic`).
- **Live Order Tracking & Official Tax Invoice (`OrderTrackingScreen`)**
  - Real-time order status timeline (`Confirmed` -> `Processing` -> `Shipped` -> `Out for Delivery` -> `Delivered`), live polling + pull-to-refresh, interactive delivery route map (`flutter_map`), and downloadable **Official Tax Invoice** PNG saved directly to device Gallery.
- **Notifications Popup (`NotificationsSheet`)**
  - Displays recent order status updates (tap to open tracking) and active promo codes with one-tap clipboard copy.
- **Authentication & Account (`AuthScreen` & `AccountScreen`)**
  - Sign In / Create Account via Firebase Auth + Backend sync, **Continue with Google** (`google_sign_in`), optional TOTP / recovery-code 2FA, profile management, order history, and About / API endpoint viewer (`AboutScreen`).
- **Responsive Phone & Tablet UI**
  - Adaptive bottom `NavigationBar` on phones and `NavigationRail` on wide tablet screens (`>= 960px`), plus animated `SplashScreen`.

---

## Tech Stack

| Layer | Technology / Package |
| --- | --- |
| Framework | Flutter (`Dart ^3.11.4`, Material 3) |
| State Management | `provider` (`^6.1.2`) |
| Networking & Persistence | `http` (`^1.2.2`), `shared_preferences` (`^2.3.2`) |
| Authentication | `google_sign_in` (`^6.2.2`), Firebase Auth REST API (`techtonic-store`) |
| Payments & QR | `qr_flutter` (`^4.1.0`), Native Android `MethodChannel` (`store.techtonic/bank_launcher`), `url_launcher` (`^6.3.1`) |
| Maps & Location | `flutter_map` (`^7.0.2`), `latlong2` (`^0.9.1`) |

---

## Project Structure

```text
lib/
├── core/
│   ├── config/        # AppConfig (API URLs, Firebase client config, store metadata)
│   ├── theme/         # AppColors, gradients, typography, card styles
│   └── utils/         # Formatters (USD/KHR), I18n (EN/KM), Validators, BankAppLauncher, CambodiaLocations
├── models/            # Product, Category, Order, PromoCode, KhqrSession, User models
├── services/          # ApiClient & FirebaseAuthRest services
├── state/             # StoreState (ChangeNotifier store)
├── widgets/           # TechTonicBrandLogo, LanguageFlagPill, NotificationsSheet, KhqrStandeeCard, TaxInvoiceSheet
└── screens/
    ├── splash/        # Animated SplashScreen
    ├── home/          # HomeScreen & promotional carousel
    ├── shop/          # ShopScreen catalog, search & filters
    ├── product/       # ProductDetailScreen
    ├── cart/          # CartScreen
    ├── checkout/      # CheckoutScreen & KHQR payment flow
    ├── orders/        # OrderTrackingScreen & OrderSuccessScreen
    ├── auth/          # AuthScreen (Sign In / Create Account / Google Sign-In / 2FA)
    └── account/       # AccountScreen & AboutScreen
test/
└── widget_test.dart   # Unit & widget test suite (responsive phone/tablet, auth, KHQR, tracking, notifications)
```

---

## Backend & API Configuration

Configured in [`lib/core/config/app_config.dart`](lib/core/config/app_config.dart) (overridable via `--dart-define`):

- **REST API Base URL:** `https://e-commerce-sigma-tawny.vercel.app/api` (`API_BASE_URL`)
- **Product Media Origin:** `https://sengkoemnan6749-source.github.io/E-commerce` (`IMAGE_BASE_URL`)
- **KHQR Gateway:** `https://khqr-aba-autoverify.vercel.app`
- **Firebase Project:** `techtonic-store` (`android/app/google-services.json`)

---

## Getting Started

### Prerequisites
- Flutter SDK (`Dart ^3.11.4`)
- Android SDK & USB Debugging enabled (or Chrome / Windows desktop target)

### Install Dependencies & Verify
```powershell
flutter pub get
flutter analyze
flutter test
```

### Run on Android / Emulator
```powershell
$env:GRADLE_USER_HOME = "D:\gradle_cache"
flutter run
```

### Build Debug APK
```powershell
$env:GRADLE_USER_HOME = "D:\gradle_cache"
flutter build apk --debug
```
Output APK: `build/app/outputs/flutter-apk/app-debug.apk`

---

## Branching Workflow

- `main` — Stable release branch ready to build and demo.
- `develop` — Integration branch for upcoming features and UI improvements.
- `feature/*` — Task-specific branches merged via Pull Request.
