import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/theme.dart';

/// OpenStreetMap widget. Tiles come from the public OSM tile server.
class OsmMap extends StatelessWidget {
  final LatLng center;
  final double zoom;
  final MapController? controller;
  final List<Marker> markers;
  final List<LatLng> route;
  final bool interactive;
  final ValueChanged<LatLng>? onTap;
  final bool showAttribution;

  const OsmMap({
    super.key,
    required this.center,
    this.zoom = 14,
    this.controller,
    this.markers = const [],
    this.route = const [],
    this.interactive = true,
    this.onTap,
    this.showAttribution = true,
  });

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        minZoom: 3,
        maxZoom: 19,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: onTap == null ? null : (_, point) => onTap!(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.ethiohub.ethiohub_app',
          maxZoom: 19,
          tileProvider: NetworkTileProvider(),
        ),
        if (route.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(
                points: route,
                strokeWidth: 6,
                color: AppColors.primary,
                borderColor: Colors.white,
                borderStrokeWidth: 2,
              ),
            ],
          ),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
        if (showAttribution)
          Positioned(
            right: 6,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '© OpenStreetMap contributors',
                style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
              ),
            ),
          ),
      ],
    );
  }
}

/// Violet pin for an event or a chosen place.
Marker placePin(LatLng point, {Color color = AppColors.primary}) => Marker(
      point: point,
      width: 44,
      height: 44,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [softShadow],
            ),
            child: const Icon(Icons.local_activity, color: Colors.white, size: 18),
          ),
        ],
      ),
    );

/// Grey dot for a start point that is not the live position.
Marker startDot(LatLng point) => Marker(
      point: point,
      width: 20,
      height: 20,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.textSecondary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
      ),
    );

/// Blue dot with a white ring, for the user's own position.
Marker userDot(LatLng point) => Marker(
      point: point,
      width: 26,
      height: 26,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.blue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(color: AppColors.blue.withValues(alpha: 0.35), blurRadius: 10, spreadRadius: 3),
          ],
        ),
      ),
    );
