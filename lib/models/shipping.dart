class DeliveryPartner {
  final String id;
  final String name;
  final String khmerName;
  final String badge;
  final String badgeKm;
  final String eta;
  final String etaKm;
  final double fee;
  final bool enabled;
  final String website;

  const DeliveryPartner({
    required this.id,
    required this.name,
    required this.khmerName,
    required this.badge,
    required this.badgeKm,
    required this.eta,
    required this.etaKm,
    required this.fee,
    required this.enabled,
    required this.website,
  });

  factory DeliveryPartner.fromJson(Map<String, dynamic> json) {
    return DeliveryPartner(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      khmerName: (json['khmerName'] ?? '').toString(),
      badge: (json['badge'] ?? '').toString(),
      badgeKm: (json['badgeKm'] ?? '').toString(),
      eta: (json['eta'] ?? '').toString(),
      etaKm: (json['etaKm'] ?? '').toString(),
      fee: (json['fee'] is num) ? (json['fee'] as num).toDouble() : 0.0,
      enabled: json['enabled'] != false,
      website: (json['website'] ?? '').toString(),
    );
  }
}

class ShippingConfig {
  final double freeShippingThreshold;
  final List<DeliveryPartner> partners;

  const ShippingConfig({
    required this.freeShippingThreshold,
    required this.partners,
  });

  static const ShippingConfig defaults = ShippingConfig(
    freeShippingThreshold: 0,
    partners: [
      DeliveryPartner(
        id: 'vireak_buntham',
        name: 'Vireak Buntham Express (VET)',
        khmerName: 'វីរៈ ប៊ុនថាំ អេចប្រេស',
        badge: 'All 25 Provinces',
        badgeKm: '២៥ រាជធានី-ខេត្ត',
        eta: '1 - 2 Business Days',
        etaKm: '១ - ២ ថ្ងៃធ្វើការ',
        fee: 1.75,
        enabled: true,
        website: 'https://vireakbuntham.com/',
      ),
      DeliveryPartner(
        id: 'jt_express',
        name: 'J&T Express Cambodia',
        khmerName: 'ជេ&ធី អេចប្រេស',
        badge: 'Door-to-Door Delivery',
        badgeKm: 'ដឹកជញ្ជូនដល់មុខផ្ទះ',
        eta: '1 - 2 Business Days',
        etaKm: '១ - ២ ថ្ងៃធ្វើការ',
        fee: 2.0,
        enabled: true,
        website: 'https://www.jtexpresskh.com/',
      ),
      DeliveryPartner(
        id: 'grab_express',
        name: 'GrabExpress Phnom Penh',
        khmerName: 'ហ្គ្រែប អេចប្រេស',
        badge: 'Same-Day Fast (1-3 hrs)',
        badgeKm: 'រហ័សក្នុងថ្ងៃតែមួយ (១-៣ ម៉ោង)',
        eta: 'Today (Within 3 Hours)',
        etaKm: 'ថ្ងៃនេះ (ក្នុងរយៈពេល ៣ ម៉ោង)',
        fee: 2.5,
        enabled: true,
        website: 'https://www.grab.com/kh/express/',
      ),
    ],
  );

  List<DeliveryPartner> get enabledPartners {
    final enabled = partners.where((p) => p.enabled).toList();
    return enabled.isNotEmpty ? enabled : defaults.partners;
  }

  ({DeliveryPartner partner, double shippingFee, bool freeShippingApplied}) resolveFee(
    String? partnerId,
    double subtotal,
  ) {
    final list = enabledPartners;
    final cleanId = (partnerId ?? '').trim().toLowerCase();
    final partner = list.firstWhere(
      (p) => p.id.toLowerCase() == cleanId,
      orElse: () => list.first,
    );
    final freeApplied = freeShippingThreshold > 0 && subtotal >= freeShippingThreshold;
    final fee = freeApplied ? 0.0 : (partner.fee * 100).round() / 100;
    return (partner: partner, shippingFee: fee, freeShippingApplied: freeApplied);
  }

  factory ShippingConfig.fromJson(Map<String, dynamic> json) {
    final threshold = (json['freeShippingThreshold'] is num)
        ? (json['freeShippingThreshold'] as num).toDouble()
        : 0.0;
    final rawPartners = json['partners'];
    final parsed = rawPartners is List
        ? rawPartners.whereType<Map<String, dynamic>>().map(DeliveryPartner.fromJson).toList()
        : defaults.partners;
    return ShippingConfig(
      freeShippingThreshold: threshold,
      partners: parsed.isNotEmpty ? parsed : defaults.partners,
    );
  }
}
