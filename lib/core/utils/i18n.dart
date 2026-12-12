class AppI18n {
  AppI18n._();

  static String t(String lang, String en, String km) {
    return lang == 'km' ? km : en;
  }

  static String translateCategory(String raw, String lang) {
    if (lang != 'km') return raw;
    final lower = raw.toLowerCase();
    if (lower.contains('audio')) return 'សំឡេង & ឧបករណ៍ស្តាប់';
    if (lower.contains('wearable')) return 'នាឡិកា & ឧបករណ៍ពាក់';
    if (lower.contains('workspace') || lower.contains('peripheral')) return 'ឧបករណ៍តុធ្វើការ';
    if (lower.contains('power') || lower.contains('mobile')) return 'ថាមពល & ការសាក';
    return raw;
  }

  static String translateBadge(String? raw, String lang) {
    if (raw == null || raw.isEmpty) return '';
    if (lang != 'km') return raw;
    switch (raw.toLowerCase()) {
      case 'best seller':
        return 'លក់ដាច់បំផុត';
      case 'new gen':
        return 'ជំនាន់ថ្មី';
      case 'popular':
        return 'ពេញនិយម';
      case 'trending':
        return 'កំពុងពេញនិយម';
      case 'hot':
        return 'លក់ដាច់ខ្លាំង';
      case 'essential':
        return 'ចាំបាច់';
      case 'limited':
        return 'មានកំណត់';
      default:
        return raw;
    }
  }

  static String formatOrderStatus(String? raw) {
    final s = (raw ?? 'Confirmed').trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    switch (s) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'processing':
      case 'packing':
        return 'Processing';
      case 'shipped':
        return 'Shipped';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        if (s.isEmpty) return 'Confirmed';
        return s.split('_').map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
    }
  }

  static String translateOrderStatus(String? raw, String lang) {
    final label = formatOrderStatus(raw);
    if (lang != 'km') return label;
    switch (label.toLowerCase()) {
      case 'pending':
        return 'កំពុងរង់ចាំ';
      case 'confirmed':
        return 'បានបញ្ជាក់';
      case 'processing':
        return 'កំពុងរៀបចំ';
      case 'shipped':
        return 'បានដឹកចេញ';
      case 'out for delivery':
        return 'កំពុងដឹកជញ្ជូន';
      case 'delivered':
        return 'បានប្រគល់ជោគជ័យ';
      case 'cancelled':
        return 'បានបោះបង់';
      default:
        return label;
    }
  }
}
