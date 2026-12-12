import 'dart:math' as math;
import 'package:latlong2/latlong.dart';

class DestinationLocation {
  final LatLng coord;
  final String label;

  const DestinationLocation({required this.coord, required this.label});
}

class CambodiaLocations {
  CambodiaLocations._();

  static const LatLng hubCoord = LatLng(11.5724, 104.8967);

  static const List<({List<String> keys, double lat, double lng, String label})> _entries = [
    (keys: ['bkk', 'boeng keng kang', '310', 'chamkarmon', 'chamkar mon'], lat: 11.5475, lng: 104.9228, label: 'BKK1 / Chamkarmon, Phnom Penh'),
    (keys: ['toul kork', 'tuol kouk', '598', '289'], lat: 11.5762, lng: 104.8924, label: 'Toul Kork, Phnom Penh'),
    (keys: ['daun penh', 'riverfront', 'wat phnom', 'central market'], lat: 11.5706, lng: 104.9259, label: 'Daun Penh, Phnom Penh'),
    (keys: ['7 makara', 'olympic', 'orusey'], lat: 11.5608, lng: 104.9135, label: '7 Makara, Phnom Penh'),
    (keys: ['sen sok', 'aeon 2', 'makro', 'kmouch'], lat: 11.5994, lng: 104.8767, label: 'Sen Sok, Phnom Penh'),
    (keys: ['mean chey', 'meanchey', 'boeng tumpun', '271', 'stung meanchey'], lat: 11.5318, lng: 104.8992, label: 'Mean Chey, Phnom Penh'),
    (keys: ['chbar ampov', 'chba ampov', 'niroth'], lat: 11.5349, lng: 104.9438, label: 'Chbar Ampov, Phnom Penh'),
    (keys: ['chroy changvar'], lat: 11.6083, lng: 104.9296, label: 'Chroy Changvar, Phnom Penh'),
    (keys: ['russey keo', 'russei kaev'], lat: 11.6163, lng: 104.9061, label: 'Russey Keo, Phnom Penh'),
    (keys: ['por senchey', 'porsenchey', 'chaom chau', 'airport'], lat: 11.5396, lng: 104.8351, label: 'Por Senchey, Phnom Penh'),
    (keys: ['dangkao', 'dangkor'], lat: 11.4981, lng: 104.8832, label: 'Dangkao, Phnom Penh'),
    (keys: ['preak pnov', 'prek pnov'], lat: 11.6623, lng: 104.8615, label: 'Prek Pnov, Phnom Penh'),
    (keys: ['siem reap', 'siemreap', 'angkor'], lat: 13.3633, lng: 103.8564, label: 'Siem Reap'),
    (keys: ['battambang'], lat: 13.0957, lng: 103.2022, label: 'Battambang'),
    (keys: ['sihanouk', 'preah sihanouk', 'kampong som'], lat: 10.6253, lng: 103.5234, label: 'Preah Sihanouk'),
    (keys: ['kampot'], lat: 10.6104, lng: 104.1815, label: 'Kampot'),
    (keys: ['kep'], lat: 10.4832, lng: 104.3167, label: 'Kep'),
    (keys: ['kampong cham'], lat: 11.9934, lng: 105.4635, label: 'Kampong Cham'),
    (keys: ['kandal', 'ta khmau', 'takhmao'], lat: 11.4833, lng: 104.9500, label: 'Ta Khmau, Kandal'),
    (keys: ['takeo'], lat: 10.9908, lng: 104.7850, label: 'Takeo'),
    (keys: ['prey veng'], lat: 11.4868, lng: 105.3253, label: 'Prey Veng'),
    (keys: ['svay rieng', 'bavet'], lat: 11.0879, lng: 105.7993, label: 'Svay Rieng'),
    (keys: ['kampong speu'], lat: 11.4533, lng: 104.5208, label: 'Kampong Speu'),
    (keys: ['kampong chhnang'], lat: 12.2500, lng: 104.6667, label: 'Kampong Chhnang'),
    (keys: ['kampong thom'], lat: 12.7111, lng: 104.8887, label: 'Kampong Thom'),
    (keys: ['pursat'], lat: 12.5388, lng: 103.9192, label: 'Pursat'),
    (keys: ['banteay meanchey', 'poipet', 'sisophon'], lat: 13.5859, lng: 102.9737, label: 'Banteay Meanchey'),
    (keys: ['koh kong'], lat: 11.6153, lng: 102.9838, label: 'Koh Kong'),
    (keys: ['kratie'], lat: 12.4881, lng: 106.0188, label: 'Kratie'),
    (keys: ['stung treng'], lat: 13.5259, lng: 105.9683, label: 'Stung Treng'),
    (keys: ['mondulkiri', 'senmonorom'], lat: 12.4558, lng: 107.1881, label: 'Mondulkiri'),
    (keys: ['ratanakiri', 'banlung'], lat: 13.7394, lng: 106.9873, label: 'Ratanakiri'),
    (keys: ['preah vihear'], lat: 13.8073, lng: 104.9805, label: 'Preah Vihear'),
    (keys: ['pailin'], lat: 12.8489, lng: 102.6093, label: 'Pailin'),
    (keys: ['oddar meanchey', 'samraong'], lat: 14.1818, lng: 103.5176, label: 'Oddar Meanchey'),
    (keys: ['tboung khmum', 'tbong khmum'], lat: 11.8891, lng: 105.6612, label: 'Tboung Khmum'),
  ];

  static DestinationLocation resolveDestination({
    String? address,
    String? city,
    String? province,
  }) {
    final haystack = [address, city, province]
        .where((e) => e != null && e.trim().isNotEmpty)
        .join(' ')
        .toLowerCase();

    for (final entry in _entries) {
      if (entry.keys.any((k) => haystack.contains(k))) {
        return DestinationLocation(
          coord: LatLng(entry.lat, entry.lng),
          label: entry.label,
        );
      }
    }

    final fallbackLabel = [city, province]
        .where((e) => e != null && e.trim().isNotEmpty)
        .join(', ');
    return DestinationLocation(
      coord: const LatLng(11.5475, 104.9228),
      label: fallbackLabel.isNotEmpty ? fallbackLabel : 'Phnom Penh',
    );
  }

  static List<LatLng> buildRouteWaypoints(LatLng destination) {
    const steps = 7;
    final points = <LatLng>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final curveOffset = math.sin(t * math.pi) * 0.004;
      final lat = hubCoord.latitude + (destination.latitude - hubCoord.latitude) * t + curveOffset;
      final lng = hubCoord.longitude + (destination.longitude - hubCoord.longitude) * t;
      points.add(LatLng(double.parse(lat.toStringAsFixed(5)), double.parse(lng.toStringAsFixed(5))));
    }
    return points;
  }
}
