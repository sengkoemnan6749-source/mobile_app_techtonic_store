class KhqrSession {
  final String transactionId;
  final String md5Hash;
  final String? txToken;
  final String billNumber;
  final String khqrString;
  final String? qrDataUrl;
  final String? deeplink;
  final String? abaScheme;
  final String? abaAndroidIntent;
  final String? abaPaywayLink;
  final String? abaPaywayMd5;
  final String? bakongScheme;
  final String? bakongAndroidIntent;
  final String bakongAccountId;
  final String merchantName;
  final double amount;
  final double expectedTotalUsd;
  final double shippingFee;
  final String? deliveryPartner;
  final String currency; // 'USD' | 'KHR'
  final String status;
  final String expiresAt;
  final bool liveVerificationEnabled;
  final bool telegramVerificationEnabled;

  const KhqrSession({
    required this.transactionId,
    required this.md5Hash,
    this.txToken,
    required this.billNumber,
    required this.khqrString,
    this.qrDataUrl,
    this.deeplink,
    this.abaScheme,
    this.abaAndroidIntent,
    this.abaPaywayLink,
    this.abaPaywayMd5,
    this.bakongScheme,
    this.bakongAndroidIntent,
    required this.bakongAccountId,
    required this.merchantName,
    required this.amount,
    required this.expectedTotalUsd,
    required this.shippingFee,
    this.deliveryPartner,
    required this.currency,
    required this.status,
    required this.expiresAt,
    required this.liveVerificationEnabled,
    required this.telegramVerificationEnabled,
  });

  factory KhqrSession.fromJson(Map<String, dynamic> json) {
    final md5 = (json['md5Hash'] ?? json['md5'] ?? '').toString();
    final qr = (json['khqrString'] ?? json['qr'] ?? '').toString();
    return KhqrSession(
      transactionId: (json['transactionId'] ?? '').toString(),
      md5Hash: md5,
      txToken: json['txToken']?.toString(),
      billNumber: (json['billNumber'] ?? 'ORDER').toString(),
      khqrString: qr,
      qrDataUrl: json['qrDataUrl']?.toString(),
      deeplink: json['deeplink']?.toString(),
      abaScheme: (json['abaScheme'] ?? json['aba_deeplink'])?.toString(),
      abaAndroidIntent: (json['abaAndroidIntent'] ?? json['aba_android_intent'])?.toString(),
      abaPaywayLink: (json['abaPaywayLink'] ?? json['aba_payway_link'])?.toString(),
      abaPaywayMd5: json['abaPaywayMd5']?.toString(),
      bakongScheme: (json['bakongScheme'] ?? json['bakong_deeplink'])?.toString(),
      bakongAndroidIntent: (json['bakongAndroidIntent'] ?? json['bakong_android_intent'])?.toString(),
      bakongAccountId: (json['bakongAccountId'] ?? 'seng_koemnan@bkrt').toString(),
      merchantName: (json['merchantName'] ?? 'TechTonic Store').toString(),
      amount: (json['amount'] is num) ? (json['amount'] as num).toDouble() : 0.0,
      expectedTotalUsd: (json['expectedTotalUsd'] is num)
          ? (json['expectedTotalUsd'] as num).toDouble()
          : ((json['amount'] is num) ? (json['amount'] as num).toDouble() : 0.0),
      shippingFee: (json['shippingFee'] is num) ? (json['shippingFee'] as num).toDouble() : 0.0,
      deliveryPartner: json['deliveryPartner']?.toString(),
      currency: (json['currency'] ?? 'USD').toString().toUpperCase(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      expiresAt: (json['expiresAt'] ?? DateTime.now().add(const Duration(minutes: 5)).toIso8601String()).toString(),
      liveVerificationEnabled: json['liveVerificationEnabled'] == true,
      telegramVerificationEnabled: json['telegramVerificationEnabled'] == true,
    );
  }

  KhqrSession copyWith({
    String? deeplink,
    String? bakongScheme,
    String? bakongAndroidIntent,
    String? abaScheme,
    String? abaAndroidIntent,
    String? abaPaywayLink,
  }) {
    return KhqrSession(
      transactionId: transactionId,
      md5Hash: md5Hash,
      txToken: txToken,
      billNumber: billNumber,
      khqrString: khqrString,
      qrDataUrl: qrDataUrl,
      deeplink: deeplink ?? this.deeplink,
      abaScheme: abaScheme ?? this.abaScheme,
      abaAndroidIntent: abaAndroidIntent ?? this.abaAndroidIntent,
      abaPaywayLink: abaPaywayLink ?? this.abaPaywayLink,
      abaPaywayMd5: abaPaywayMd5,
      bakongScheme: bakongScheme ?? this.bakongScheme,
      bakongAndroidIntent: bakongAndroidIntent ?? this.bakongAndroidIntent,
      bakongAccountId: bakongAccountId,
      merchantName: merchantName,
      amount: amount,
      expectedTotalUsd: expectedTotalUsd,
      shippingFee: shippingFee,
      deliveryPartner: deliveryPartner,
      currency: currency,
      status: status,
      expiresAt: expiresAt,
      liveVerificationEnabled: liveVerificationEnabled,
      telegramVerificationEnabled: telegramVerificationEnabled,
    );
  }
}

class KhqrVerifyResult {
  final bool success;
  final String status; // 'PENDING', 'PAID', 'REJECTED', 'AWAITING_ADMIN'
  final String? verifiedBy;
  final String? payerAccountName;
  final String? transactionId;
  final String? md5Hash;
  final double? amount;
  final String? currency;
  final String? paidAt;
  final String? message;

  const KhqrVerifyResult({
    required this.success,
    required this.status,
    this.verifiedBy,
    this.payerAccountName,
    this.transactionId,
    this.md5Hash,
    this.amount,
    this.currency,
    this.paidAt,
    this.message,
  });

  bool get isPaid => status == 'PAID';

  factory KhqrVerifyResult.fromJson(Map<String, dynamic> json) {
    final bakongData = json['bakongData'] is Map ? json['bakongData'] as Map : null;
    final tx = json['transaction'] is Map ? json['transaction'] as Map : null;
    final txDetails = tx?['paymentDetails'] is Map ? tx!['paymentDetails'] as Map : null;
    final payer = json['payerAccountName'] ??
        bakongData?['fromAccountName'] ??
        txDetails?['fromAccountName'] ??
        txDetails?['payerName'] ??
        txDetails?['fromAccountId'];

    return KhqrVerifyResult(
      success: json['success'] == true || json['status'] == 'PAID',
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      verifiedBy: json['verifiedBy']?.toString(),
      payerAccountName: payer?.toString(),
      transactionId: json['transactionId']?.toString(),
      md5Hash: (json['md5Hash'] ?? json['md5'])?.toString(),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : (tx?['amount'] is num ? (tx!['amount'] as num).toDouble() : null),
      currency: (json['currency'] ?? tx?['currency'])?.toString(),
      paidAt: json['paidAt']?.toString(),
      message: json['message']?.toString(),
    );
  }
}
