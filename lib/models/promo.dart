class PromoCodeModel {
  final String code;
  final String type; // 'fixed' | 'percentage'
  final double value;
  final double minSubtotal;
  final String? expiresAt;
  final String description;

  const PromoCodeModel({
    required this.code,
    required this.type,
    required this.value,
    required this.minSubtotal,
    this.expiresAt,
    required this.description,
  });

  factory PromoCodeModel.fromJson(Map<String, dynamic> json) {
    return PromoCodeModel(
      code: (json['code'] ?? '').toString().toUpperCase(),
      type: (json['type'] ?? 'fixed').toString(),
      value: (json['value'] is num) ? (json['value'] as num).toDouble() : 0.0,
      minSubtotal: (json['minSubtotal'] is num) ? (json['minSubtotal'] as num).toDouble() : 0.0,
      expiresAt: json['expiresAt']?.toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}

class PromoValidationResult {
  final bool valid;
  final String code;
  final String type;
  final double value;
  final double discountAmount;
  final String message;

  const PromoValidationResult({
    required this.valid,
    required this.code,
    required this.type,
    required this.value,
    required this.discountAmount,
    required this.message,
  });

  factory PromoValidationResult.fromJson(Map<String, dynamic> json) {
    return PromoValidationResult(
      valid: json['valid'] == true,
      code: (json['code'] ?? '').toString().toUpperCase(),
      type: (json['type'] ?? 'fixed').toString(),
      value: (json['value'] is num) ? (json['value'] as num).toDouble() : 0.0,
      discountAmount: (json['discountAmount'] is num) ? (json['discountAmount'] as num).toDouble() : 0.0,
      message: (json['message'] ?? '').toString(),
    );
  }
}
