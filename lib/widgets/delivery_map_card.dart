import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/cambodia_locations.dart';
import '../core/utils/i18n.dart';
import '../models/order.dart';

class DeliveryMapCard extends StatefulWidget {
  final String orderStatus;
  final ShippingAddress shippingAddress;
  final String language;

  const DeliveryMapCard({
    super.key,
    required this.orderStatus,
    required this.shippingAddress,
    required this.language,
  });

  @override
  State<DeliveryMapCard> createState() => _DeliveryMapCardState();
}

class _DeliveryMapCardState extends State<DeliveryMapCard> {
  final MapController _mapController = MapController();
  bool _satelliteMode = true;

  LatLng _courierPosition(List<LatLng> route) {
    final s = widget.orderStatus.toLowerCase().replaceAll(' ', '_');
    if (s.contains('deliver') && !s.contains('out')) return route.last;
    if (s.contains('out')) return route[6];
    if (s.contains('ship')) return route[3];
    if (s.contains('process')) return route[1];
    return route.first;
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final dest = CambodiaLocations.resolveDestination(
      address: widget.shippingAddress.address,
      city: widget.shippingAddress.city,
      province: widget.shippingAddress.province,
    );
    final route = CambodiaLocations.buildRouteWaypoints(dest.coord);
    final courierCoord = _courierPosition(route);
    final center = LatLng(
      (route.first.latitude + route.last.latitude) / 2,
      (route.first.longitude + route.last.longitude) / 2,
    );

    final tileUrl = _satelliteMode
        ? 'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}'
        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppI18n.t(lang, 'Delivery Route', 'ផ្លូវដឹកជញ្ជូន'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      Text(
                        'Toul Kork Hub → ${dest.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.slate500),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MapModePill(
                        label: AppI18n.t(lang, 'Sat', 'ផ្កាយ'),
                        selected: _satelliteMode,
                        onTap: () => setState(() => _satelliteMode = true),
                      ),
                      _MapModePill(
                        label: AppI18n.t(lang, 'Map', 'ផែនទី'),
                        selected: !_satelliteMode,
                        onTap: () => setState(() => _satelliteMode = false),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 240,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 12.2,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: tileUrl,
                      userAgentPackageName: 'store.techtonic.mobile',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: route,
                          strokeWidth: 5,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: route.first,
                          width: 34,
                          height: 34,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.slate900,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.store_rounded, color: Colors.white, size: 17),
                          ),
                        ),
                        Marker(
                          point: route.last,
                          width: 34,
                          height: 34,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                        Marker(
                          point: courierCoord,
                          width: 38,
                          height: 38,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2.5),
                            ),
                            child: const Icon(Icons.delivery_dining_rounded, color: Colors.white, size: 19),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Column(
                    children: [
                      _MapControlBtn(
                        icon: Icons.add_rounded,
                        onTap: () {
                          final z = _mapController.camera.zoom + 1;
                          _mapController.move(_mapController.camera.center, z.clamp(3, 18));
                        },
                      ),
                      const SizedBox(height: 6),
                      _MapControlBtn(
                        icon: Icons.remove_rounded,
                        onTap: () {
                          final z = _mapController.camera.zoom - 1;
                          _mapController.move(_mapController.camera.center, z.clamp(3, 18));
                        },
                      ),
                      const SizedBox(height: 6),
                      _MapControlBtn(
                        icon: Icons.my_location_rounded,
                        onTap: () => _mapController.move(center, 12.2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapControlBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.slate900.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}

class _MapModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MapModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x0D0F172A),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.slate950 : AppColors.slate500,
          ),
        ),
      ),
    );
  }
}
