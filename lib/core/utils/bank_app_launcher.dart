import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

enum CambodiaBankApp {
  aba(
    packages: ['com.paygo24.ibank', 'com.ababank.mobile'],
    scheme: 'abamobilebank://',
    playStorePackage: 'com.paygo24.ibank',
    displayName: 'ABA Mobile',
  ),
  bakong(
    packages: ['jp.co.soramitsu.bakong', 'kh.gov.nbc.bakong'],
    scheme: 'bakong://',
    playStorePackage: 'jp.co.soramitsu.bakong',
    displayName: 'Bakong App',
  ),
  acleda(
    packages: ['com.acledabank.mobile', 'com.domain.acledabankqr'],
    scheme: 'acledamobile://',
    playStorePackage: 'com.acledabank.mobile',
    displayName: 'ACLEDA Mobile',
  );

  final List<String> packages;
  final String scheme;
  final String playStorePackage;
  final String displayName;

  const CambodiaBankApp({
    required this.packages,
    required this.scheme,
    required this.playStorePackage,
    required this.displayName,
  });
}

class BankAppLauncher {
  BankAppLauncher._();

  static const MethodChannel _channel = MethodChannel('store.techtonic/bank_launcher');

  static Future<bool> _tryOpenDeepLink(String url, {String? packageName}) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    try {
      final launched = await _channel.invokeMethod<bool>(
        'openDeepLink',
        {
          'url': trimmed,
          if (packageName != null && packageName.isNotEmpty) 'packageName': packageName,
        },
      );
      if (launched == true) return true;
    } catch (_) {}

    if (packageName == null) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null) {
        try {
          if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            return true;
          }
        } catch (_) {}
      }
    }
    return false;
  }

  static Future<bool> _saveQrPngToGallery(Uint8List? bytes, String? billNumber) async {
    if (bytes == null || bytes.isEmpty) return false;
    final cleanBill = (billNumber ?? 'TechTonic').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    try {
      final saved = await _channel.invokeMethod<String>(
        'saveInvoicePng',
        {
          'bytes': bytes,
          'fileName': 'KHQR_$cleanBill.png',
        },
      );
      return saved != null && saved.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<({
    bool openedApp,
    bool openedStore,
    bool copiedQr,
    bool directPaymentLink,
    bool savedQrImage,
  })> openBankApp(
    CambodiaBankApp app, {
    String? khqrString,
    String? bakongDeeplink,
    String? abaScheme,
    String? abaAndroidIntent,
    String? abaPaywayLink,
    Uint8List? qrImageBytes,
    String? billNumber,
  }) async {
    var copiedQr = false;
    var savedQrImage = false;
    final qr = khqrString?.trim() ?? '';
    if (qr.isNotEmpty) {
      try {
        await Clipboard.setData(ClipboardData(text: qr));
        copiedQr = true;
      } catch (_) {}
    }

    if (app == CambodiaBankApp.aba) {
      final abaUrl = abaScheme?.trim() ?? '';
      final abaIntent = abaAndroidIntent?.trim() ?? '';
      if (abaUrl.isNotEmpty || abaIntent.isNotEmpty) {
        if ((abaUrl.isNotEmpty && await _tryOpenDeepLink(abaUrl, packageName: 'com.paygo24.ibank')) ||
            (abaIntent.isNotEmpty && await _tryOpenDeepLink(abaIntent)) ||
            (abaUrl.isNotEmpty && await _tryOpenDeepLink(abaUrl, packageName: 'com.ababank.mobile')) ||
            (abaUrl.isNotEmpty && await _tryOpenDeepLink(abaUrl))) {
          return (
            openedApp: true,
            openedStore: false,
            copiedQr: copiedQr,
            directPaymentLink: true,
            savedQrImage: false,
          );
        }
      }
      final paywayUrl = abaPaywayLink?.trim() ?? '';
      if (paywayUrl.isNotEmpty) {
        if (await _tryOpenDeepLink(paywayUrl, packageName: 'com.paygo24.ibank') ||
            await _tryOpenDeepLink(paywayUrl)) {
          return (
            openedApp: true,
            openedStore: false,
            copiedQr: copiedQr,
            directPaymentLink: true,
            savedQrImage: false,
          );
        }
      }
      savedQrImage = await _saveQrPngToGallery(qrImageBytes, billNumber);
    } else if (app == CambodiaBankApp.bakong) {
      final dl = bakongDeeplink?.trim() ?? '';
      final isValidDirectLink = dl.startsWith('https://') ||
          dl.startsWith('http://') ||
          dl.startsWith('bakong://');
      if (isValidDirectLink) {
        if (await _tryOpenDeepLink(dl, packageName: 'jp.co.soramitsu.bakong') ||
            await _tryOpenDeepLink(dl, packageName: 'kh.gov.nbc.bakong') ||
            await _tryOpenDeepLink(dl)) {
          return (
            openedApp: true,
            openedStore: false,
            copiedQr: copiedQr,
            directPaymentLink: true,
            savedQrImage: false,
          );
        }
      }
      savedQrImage = await _saveQrPngToGallery(qrImageBytes, billNumber);
    } else if (app == CambodiaBankApp.acleda) {
      savedQrImage = await _saveQrPngToGallery(qrImageBytes, billNumber);
    }

    try {
      final launched = await _channel.invokeMethod<bool>(
        'openApp',
        {'packages': app.packages},
      );
      if (launched == true) {
        return (
          openedApp: true,
          openedStore: false,
          copiedQr: copiedQr,
          directPaymentLink: false,
          savedQrImage: savedQrImage,
        );
      }
    } catch (_) {
      // Fall through to URL scheme / Google Play fallback
    }

    if (await _tryOpenDeepLink(app.scheme)) {
      return (
        openedApp: true,
        openedStore: false,
        copiedQr: copiedQr,
        directPaymentLink: false,
        savedQrImage: savedQrImage,
      );
    }

    final storeUri = Uri.parse(
      'https://play.google.com/store/apps/details?id=${app.playStorePackage}',
    );
    var openedStore = false;
    try {
      openedStore = await launchUrl(storeUri, mode: LaunchMode.externalApplication);
    } catch (_) {}

    return (
      openedApp: false,
      openedStore: openedStore,
      copiedQr: copiedQr,
      directPaymentLink: false,
      savedQrImage: savedQrImage,
    );
  }
}
