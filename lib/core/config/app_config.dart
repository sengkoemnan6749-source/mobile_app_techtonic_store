class AppConfig {
  AppConfig._();

  static const String appName = 'TechTonic Store';
  static const String appSlogan = 'Engineered for the Modern Digital Lifestyle';

  /// Live Express + Firestore backend from F:\E-Commerce
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://e-commerce-sigma-tawny.vercel.app/api',
  );

  /// Static web asset origin hosting /images/products/* & /images/logo/*
  static const String imageBaseUrl = String.fromEnvironment(
    'IMAGE_BASE_URL',
    defaultValue: 'https://sengkoemnan6749-source.github.io/E-commerce',
  );

  /// Bakong KHQR auto-verify gateway
  static const String khqrGatewayUrl = 'https://khqr-aba-autoverify.vercel.app';

  /// Public Firebase Web Client Configuration for project `techtonic-store`
  static const String firebaseApiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'AIzaSyDJ9og8NPmiRS_DcRfsn2gz7CCNLc2M3W4',
  );
  static const String firebaseProjectId = 'techtonic-store';
  static const String firebaseAuthDomain = 'techtonic-store.firebaseapp.com';
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '682902942732-nipq046updhegckeper2abaoilddtnpv.apps.googleusercontent.com',
  );

  static const double khrRate = 4100.0;
  static const String storeAddressEn = '#271 Monireth Blvd, Toul Kork, Phnom Penh, Cambodia';
  static const String storeAddressKm = 'ផ្ទះលេខ ២៧១ មហាវិថីមុនីរ៉េត ទួលគោក រាជធានីភ្នំពេញ';
  static const String storePhone = '+855 23 888 999';
  static const String storeEmail = 'support@techtonic.store';
  static const String telegramSupportUrl = 'https://t.me/techtonic_kh';
  static const String telegramOrderBot = '@techtonic_order_2026_bot';
  static const String vatTin = 'K009-902381204';
}
