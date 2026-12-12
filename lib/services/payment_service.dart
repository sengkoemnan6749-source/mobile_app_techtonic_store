import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import '../models/cart_item.dart';
import '../models/khqr_session.dart';
import 'api_client.dart';

class PaymentService {
  final ApiClient _api;

  const PaymentService(this._api);

  Future<KhqrSession> initiateKhqrPayment({
    required String currency,
    required List<CartItem> items,
    String? promoCode,
    String? deliveryPartner,
  }) async {
    final normalizedCurrency = currency.toUpperCase() == 'KHR' ? 'KHR' : 'USD';
    final res = await _api.post('/payments/khqr', body: {
      'currency': normalizedCurrency,
      'items': items.map((e) => e.toJson()).toList(),
      if (promoCode != null && promoCode.trim().isNotEmpty) 'promoCode': promoCode.trim().toUpperCase(),
      if (deliveryPartner != null && deliveryPartner.trim().isNotEmpty) 'deliveryPartner': deliveryPartner.trim(),
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      var session = KhqrSession.fromJson(data);
      final missingBakongDl = (session.deeplink == null || session.deeplink!.trim().isEmpty) &&
          (session.bakongScheme == null || session.bakongScheme!.trim().isEmpty);
      if (missingBakongDl && session.khqrString.trim().isNotEmpty) {
        final fallbackDl = await _fetchOfficialBakongShortLink(session.khqrString.trim());
        if (fallbackDl != null && fallbackDl.isNotEmpty) {
          session = session.copyWith(
            deeplink: fallbackDl,
            bakongScheme: fallbackDl,
            bakongAndroidIntent: fallbackDl,
          );
        }
      }
      return session;
    }
    throw const ApiException('Failed to initiate Bakong KHQR session.');
  }

  /// Generates official NBC Bakong shortLink directly from the exact session KHQR string
  /// (same MD5 hash) with full PNG sourceInfo if the backend did not return a deeplink.
  Future<String?> _fetchOfficialBakongShortLink(String khqrString) async {
    try {
      final resp = await http
          .post(
            Uri.parse('https://api-bakong.nbc.gov.kh/v1/generate_deeplink_by_qr'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'qr': khqrString,
              'sourceInfo': {
                'appIconUrl': '${AppConfig.khqrGatewayUrl}/nanpay_logo.png',
                'appName': AppConfig.appName,
                'appDeepLinkCallback': AppConfig.khqrGatewayUrl,
              },
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final json = jsonDecode(resp.body);
        if (json is Map && json['responseCode'] == 0 && json['data'] is Map) {
          final shortLink = json['data']['shortLink']?.toString().trim();
          if (shortLink != null && shortLink.startsWith('https://')) {
            return shortLink;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<KhqrVerifyResult> verifyKhqrPayment({
    required String transactionId,
    String? md5Hash,
    String? abaMd5,
    String? txToken,
    String mode = 'poll',
  }) async {
    final res = await _api.post('/payments/khqr/verify', body: {
      if (transactionId.isNotEmpty) 'transactionId': transactionId,
      if (md5Hash != null && md5Hash.isNotEmpty) ...{
        'md5': md5Hash,
        'md5Hash': md5Hash,
      },
      if (abaMd5 != null && abaMd5.isNotEmpty) 'abaMd5': abaMd5,
      if (txToken != null && txToken.isNotEmpty) 'txToken': txToken,
      'mode': mode,
    });
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return KhqrVerifyResult.fromJson(data);
    }
    return KhqrVerifyResult.fromJson(res);
  }
}
