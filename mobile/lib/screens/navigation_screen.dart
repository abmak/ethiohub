import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../core/theme.dart';
import '../widgets/osm_map.dart';

/// Live navigation to an event: user position, road route and ETA.
class NavigationScreen extends StatefulWidget {
  final String title;
  final String? subtitle;
  final LatLng destination;

  const NavigationScreen({
    super.key,
    required this.title,
    required this.destination,
    this.subtitle,
  });

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final _map = MapController();
  StreamSubscription<Position>? _positions;

  LatLng? _me;
  GeoRoute? _route;
  String status = 'Getting your location…';
  String? problem;
  bool busy = true;
  bool following = false;
  bool livePosition = false;
  bool _fitted = false;
  LatLng? _routeFrom;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _positions?.cancel();
    super.dispose();
  }

  /// Moves the camera. Safe before the map widget is ready.
  void _moveTo(LatLng point, double zoom) {
    try {
      _map.move(point, zoom);
    } catch (_) {}
  }

  /// Shows the whole route on the map. Safe before the map widget is ready.
  void _fitRoute() {
    final from = _me;
    if (from == null) return;
    final points = (_route != null && _route!.points.length > 1)
        ? _route!.points
        : <LatLng>[from, widget.destination];
    try {
      _map.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.fromLTRB(50, 150, 60, 290),
          maxZoom: 16,
        ),
      );
      _fitted = true;
    } catch (_) {
      _moveTo(widget.destination, 13);
    }
  }

  Future<void> _start() async {
    _positions?.cancel();
    _positions = null;
    _fitted = false;
    setState(() {
      busy = true;
      problem = null;
      status = 'Getting your location…';
    });

    final permission = await Geo.permissionProblem();
    if (!mounted) return;
    if (permission != null) {
      await _useNearbyStart(permission);
      return;
    }

    final position = await Geo.current();
    if (!mounted) return;
    if (position == null) {
      await _useNearbyStart('Cannot read your position. Check that location is on.');
      return;
    }

    _me = LatLng(position.latitude, position.longitude);
    livePosition = true;
    await _updateRoute();
    if (!mounted) return;
    setState(() => busy = false);
    _fitRoute();

    _positions?.cancel();
    _positions = Geo.stream().listen((position) {
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() => _me = point);
      if (following) {
        double zoom = 16;
        try {
          zoom = _map.camera.zoom < 15 ? 16 : _map.camera.zoom;
        } catch (_) {}
        _moveTo(point, zoom);
      }
      if (_routeFrom == null || Geo.distanceTo(_routeFrom!, point) > 80) {
        _updateRoute();
      }
    });
  }

  /// Keeps the screen useful when the phone or the browser gives no position.
  Future<void> _useNearbyStart(String message) async {
    _positions?.cancel();
    _positions = null;
    livePosition = false;
    _me = Geo.nearbyStart(widget.destination);
    setState(() {
      problem = message;
      busy = true;
    });
    await _updateRoute();
    if (!mounted) return;
    setState(() => busy = false);
    _fitRoute();
  }

  Future<void> _updateRoute() async {
    final from = _me;
    if (from == null) return;
    final route = await Geo.route(from, widget.destination);
    if (!mounted) return;
    setState(() {
      _route = route;
      _routeFrom = from;
      if (route == null) {
        status = 'No road route found for this place.';
      } else if (livePosition) {
        status = 'By car · live position';
      } else {
        status = 'By car · start point near you';
      }
    });
    if (!_fitted) _fitRoute();
  }

  void _recenter() {
    setState(() => following = true);
    final point = _me;
    if (point != null) _moveTo(point, 16);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: OsmMap(
              controller: _map,
              center: widget.destination,
              zoom: 13,
              route: _route?.points ?? const [],
              markers: [
                placePin(widget.destination),
                if (_me != null) (livePosition ? userDot(_me!) : startDot(_me!)),
              ],
              onTap: null,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RoundButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [softShadow],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          if ((widget.subtitle ?? '').isNotEmpty)
                            Text(widget.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 14,
            bottom: 214,
            child: Column(
              children: [
                _RoundButton(
                  icon: following ? Icons.my_location : Icons.location_searching,
                  onTap: _recenter,
                  tooltip: 'Follow my position',
                ),
                const SizedBox(height: 10),
                _RoundButton(icon: Icons.fit_screen_outlined, onTap: _fitRoute, tooltip: 'Show whole route'),
                const SizedBox(height: 10),
                _RoundButton(icon: Icons.refresh, onTap: _start, tooltip: 'Refresh route'),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 14, AppSpacing.lg, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                          child: const Icon(Icons.navigation_outlined, color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _route == null
                                    ? 'Route'
                                    : '${Geo.distanceText(_route!.meters)} · ${Geo.durationText(_route!.seconds)}',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                              ),
                              Text(status,
                                  maxLines: 2,
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        if (busy)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                          ),
                      ],
                    ),
                    if (problem != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 15, color: AppColors.warning),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(problem!,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: problem != null
                                ? _start
                                : () => setState(() => following = !following),
                            icon: Icon(
                              problem != null
                                  ? Icons.my_location
                                  : (following ? Icons.pause_circle_outline : Icons.play_circle_outline),
                              size: 18,
                            ),
                            label: Text(
                              problem != null
                                  ? 'Use my location'
                                  : (following ? 'Following you' : 'Follow me'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _start,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('New route'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Map data © OpenStreetMap contributors. Route by OSRM.',
                      style: TextStyle(fontSize: 10, color: AppColors.textSecondary.withValues(alpha: 0.9)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _RoundButton({required this.icon, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 21, color: AppColors.textPrimary)),
        ),
      ),
    );
  }
}
