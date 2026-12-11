import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// A route from OpenStreetMap's public routing service (OSRM).
class GeoRoute {
  final List<LatLng> points;
  final double meters;
  final double seconds;

  const GeoRoute({required this.points, required this.meters, required this.seconds});
}

class Geo {
  /// Addis Ababa city centre. Used when no better point is known.
  static const addisAbaba = LatLng(9.0192, 38.7525);

  /// Result of a permission check.
  /// Returns null when location can be used, else a message for the user.
  static Future<String?> permissionProblem() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'Location is off. Turn on GPS or location services, then try again.';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission().timeout(
        const Duration(seconds: 25),
        onTimeout: () => LocationPermission.denied,
      );
    }
    if (permission == LocationPermission.denied) {
      return 'Location permission is denied. Allow it for EthioHub in your settings.';
    }
    if (permission == LocationPermission.deniedForever) {
      return 'Location permission is blocked. Allow it for EthioHub in your settings.';
    }
    return null;
  }

  static Future<Position?> current() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 15));
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  static Stream<Position> stream() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 8,
        ),
      );

  /// Road route between two points, from the OSRM demo server.
  static Future<GeoRoute?> route(LatLng from, LatLng to) async {
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson',
    );
    try {
      final response = await http.get(url, headers: {'Accept': 'application/json'}).timeout(
            const Duration(seconds: 12),
          );
      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = (body['routes'] as List?) ?? const [];
      if (routes.isEmpty) return null;
      final first = routes.first as Map<String, dynamic>;
      final geometry = first['geometry'] as Map<String, dynamic>?;
      final coords = (geometry?['coordinates'] as List?) ?? const [];
      final points = coords
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      return GeoRoute(
        points: points,
        meters: (first['distance'] as num?)?.toDouble() ?? 0,
        seconds: (first['duration'] as num?)?.toDouble() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// Start point used when the device gives no position, so the route and
  /// the ETA still show. City centre when the event is in Addis Ababa.
  static LatLng nearbyStart(LatLng destination) {
    if (distanceTo(addisAbaba, destination) < 30000) return addisAbaba;
    return LatLng(destination.latitude - 0.02, destination.longitude - 0.02);
  }

  static double distanceTo(LatLng from, LatLng to) =>
      const Distance().as(LengthUnit.Meter, from, to);

  static String distanceText(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(meters < 10000 ? 1 : 0)} km';
  }

  static String durationText(double seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours h' : '$hours h $rest min';
  }

  /// Builds an OpenStreetMap link, for "open in a browser map".
  static Uri osmLink(LatLng point, {String? label}) => Uri.parse(
        'https://www.openstreetmap.org/'
        '?mlat=${point.latitude}&mlon=${point.longitude}#map=17/${point.latitude}/${point.longitude}',
      );
}
