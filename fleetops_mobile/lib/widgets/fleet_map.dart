import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/fleet_theme.dart';
import '../utils/osm.dart';

/// Web LiveTripMap stand-in — OSM.fr tiles + markers + optional trail.
class FleetMap extends StatelessWidget {
  const FleetMap({
    super.key,
    this.height = 200,
    this.points = const [],
    this.focusIndex,
    this.livePosition,
    this.trail = const [],
    this.onTap,
    this.interactive = true,
    this.markerLabel,
  });

  final double height;
  final List<({String name, double? lat, double? lng, String? type})> points;
  final int? focusIndex;
  final LatLng? livePosition;
  final List<LatLng> trail;
  final void Function(LatLng)? onTap;
  final bool interactive;
  final String? markerLabel;

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];
    final coords = <LatLng>[];

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      if (p.lat == null || p.lng == null) continue;
      final ll = LatLng(p.lat!, p.lng!);
      coords.add(ll);
      final hot = focusIndex == i;
      markers.add(
        Marker(
          point: ll,
          width: 28,
          height: 28,
          child: Container(
            decoration: BoxDecoration(
              color: hot ? FleetTheme.primary : FleetTheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: FleetTheme.primary, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              '${i + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: hot ? FleetTheme.primaryFg : FleetTheme.primary,
              ),
            ),
          ),
        ),
      );
    }

    if (livePosition != null) {
      coords.add(livePosition!);
      markers.add(
        Marker(
          point: livePosition!,
          width: 36,
          height: 36,
          child: Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: FleetTheme.info,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(color: FleetTheme.info.withValues(alpha: 0.4), blurRadius: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final center = livePosition ?? (coords.isNotEmpty ? coords.first : osmDhaka);
    final bounds = coords.length >= 2
        ? LatLngBounds.fromPoints([...coords, ...trail])
        : null;

    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: coords.isEmpty ? 12 : 13,
            initialCameraFit: bounds == null
                ? null
                : CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(36)),
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
            onTap: onTap == null ? null : (tap, ll) => onTap!(ll),
          ),
          children: [
            TileLayer(
              urlTemplate: osmTileUrl,
              subdomains: osmSubdomains,
              userAgentPackageName: 'com.fleetops.fleetops_mobile',
            ),
            if (trail.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(points: trail, color: FleetTheme.info.withValues(alpha: 0.7), strokeWidth: 3),
                ],
              ),
            if (coords.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(points: coords, color: FleetTheme.primary.withValues(alpha: 0.45), strokeWidth: 3),
                ],
              ),
            MarkerLayer(markers: markers),
            if (markerLabel != null)
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: FleetTheme.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(markerLabel!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
