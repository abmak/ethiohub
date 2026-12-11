import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/geo.dart';
import '../core/theme.dart';
import '../widgets/osm_map.dart';

/// Full screen map. The user taps a place and the screen returns its point.
class MapPickerScreen extends StatefulWidget {
  final LatLng? initial;
  final String? venue;

  const MapPickerScreen({super.key, this.initial, this.venue});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _map = MapController();
  LatLng? picked;
  bool locating = false;

  @override
  void initState() {
    super.initState();
    picked = widget.initial;
  }

  Future<void> _useMyLocation() async {
    setState(() => locating = true);
    final problem = await Geo.permissionProblem();
    if (!mounted) return;
    if (problem != null) {
      setState(() => locating = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    final position = await Geo.current();
    if (!mounted) return;
    setState(() => locating = false);
    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot read your position right now.')),
      );
      return;
    }
    final point = LatLng(position.latitude, position.longitude);
    setState(() => picked = point);
    _map.move(point, 16);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.venue == null || widget.venue!.isEmpty ? 'Pick event location' : 'Pick location'),
        actions: [
          TextButton(
            onPressed: picked == null ? null : () => Navigator.pop(context, picked),
            child: const Text('Use pin'),
          ),
        ],
      ),
      body: Stack(
        children: [
          OsmMap(
            controller: _map,
            center: picked ?? Geo.addisAbaba,
            zoom: picked == null ? 13 : 16,
            markers: picked == null ? const [] : [placePin(picked!)],
            onTap: (point) => setState(() => picked = point),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
                boxShadow: [softShadow],
              ),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Tap the map to drop the pin on your venue.',
                        style: TextStyle(fontSize: 12.5)),
                  ),
                  if (locating)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  else
                    IconButton(
                      onPressed: _useMyLocation,
                      icon: const Icon(Icons.my_location, size: 19, color: AppColors.primary),
                      tooltip: 'Use my location',
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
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
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      picked == null
                          ? 'No place chosen yet'
                          : '${picked!.latitude.toStringAsFixed(5)}, ${picked!.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Text('Map data © OpenStreetMap contributors',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _useMyLocation,
                            icon: const Icon(Icons.my_location, size: 17),
                            label: const Text('My location'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: picked == null ? null : () => Navigator.pop(context, picked),
                            child: const Text('Use this location'),
                          ),
                        ),
                      ],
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
