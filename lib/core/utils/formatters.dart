import 'dart:convert';
import 'dart:typed_data';

import '../config/app_config.dart';

class AppFormatters {
  AppFormatters._();

  static String formatUsd(num? amount) {
    final val = (amount ?? 0).toDouble();
    final negative = val < 0;
    final fixed = val.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = _withCommas(parts[0]);
    return '${negative ? '-' : ''}\$$intPart.${parts[1]}';
  }

  static String formatKhr(num? amountUsd) {
    final khr = ((amountUsd ?? 0).toDouble() * AppConfig.khrRate).round();
    return '${_withCommas(khr.toString())} ៛';
  }

  static String formatKhrRaw(num? amountKhr) {
    final khr = (amountKhr ?? 0).round();
    return '${_withCommas(khr.toString())} ៛';
  }

  static String _withCommas(String digits) {
    final buffer = StringBuffer();
    var count = 0;
    for (var i = digits.length - 1; i >= 0; i--) {
      buffer.write(digits[i]);
      count++;
      if (count == 3 && i != 0) {
        buffer.write(',');
        count = 0;
      }
    }
    return buffer.toString().split('').reversed.join();
  }

  static DateTime? parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is Map) {
      final secs = raw['_seconds'] ?? raw['seconds'];
      if (secs is num) {
        final nanos = raw['_nanoseconds'] ?? raw['nanoseconds'] ?? 0;
        final ms = (secs * 1000).round() + ((nanos is num ? nanos : 0) / 1000000).round();
        return DateTime.fromMillisecondsSinceEpoch(ms);
      }
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim());
    }
    return null;
  }

  static String formatDate(dynamic raw, {bool includeTime = false}) {
    final dt = parseDate(raw)?.toLocal();
    if (dt == null) return '-';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final datePart = '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    if (!includeTime) return datePart;
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$datePart • $hour12:$min $amPm';
  }

  static String resolveImageUrl(String? rawPath) {
    final path = (rawPath ?? '').trim();
    if (path.isEmpty || path.contains('unsplash.com')) {
      return '${AppConfig.imageBaseUrl}/images/products/prod-001-main.png';
    }
    if (path.startsWith('data:image/')) {
      return path;
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final clean = path.startsWith('/') ? path : '/$path';
    return '${AppConfig.imageBaseUrl}$clean';
  }

  static Uint8List? decodeBase64DataUrl(String? dataUrl) {
    if (dataUrl == null || !dataUrl.startsWith('data:')) return null;
    final commaIdx = dataUrl.indexOf(',');
    if (commaIdx == -1) return null;
    try {
      return base64Decode(dataUrl.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }
}
