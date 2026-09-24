import 'dart:convert';
import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:thirty_more_meters/services/log_service.dart';

class BuildingBounds {
  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;

  const BuildingBounds({
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
  });

  factory BuildingBounds.fromPoints(List<LatLng> points) {
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    return BuildingBounds(
      minLat: minLat,
      maxLat: maxLat,
      minLng: minLng,
      maxLng: maxLng,
    );
  }

  bool contains(LatLng point) {
    return point.latitude >= minLat &&
        point.latitude <= maxLat &&
        point.longitude >= minLng &&
        point.longitude <= maxLng;
  }
}

class BuildingPolygon {
  final List<LatLng> points;
  final LatLng centroid;
  final BuildingBounds bounds;

  const BuildingPolygon({
    required this.points,
    required this.centroid,
    required this.bounds,
  });
}

class BuildingService {
  static const String _overpassUrl = 'https://overpass-api.de/api/interpreter';
  static const double _defaultRadiusMeters = 200.0;
  static const double _defaultOffsetMeters = 5.0;

  /// Fetches building footprints around [center] from OpenStreetMap
  /// via the Overpass API.
  static Future<List<BuildingPolygon>> fetchBuildings(
    LatLng center, {
    double radiusMeters = _defaultRadiusMeters,
  }) async {
    final query =
        '[out:json]; way["building"](around:$radiusMeters,'
        '${center.latitude},${center.longitude}); out geom;';

    LogService.log(
      'BuildingService.fetchBuildings center=(${center.latitude}, ${center.longitude}) radius=$radiusMeters',
    );

    try {
      final response = await http.post(
        Uri.parse(_overpassUrl),
        body: {'data': query},
        headers: {'User-Agent': 'ThirtyMoreMeters/1.0 (Flutter app)'},
      );

      if (response.statusCode != 200) {
        LogService.log(
          'BuildingService.fetchBuildings HTTP ${response.statusCode}',
        );
        return [];
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = data['elements'] as List<dynamic>? ?? [];
      final buildings = <BuildingPolygon>[];

      for (final element in elements) {
        if (element is! Map<String, dynamic>) continue;
        if (element['type'] != 'way') continue;

        final geometry = element['geometry'] as List<dynamic>?;
        if (geometry == null || geometry.isEmpty) continue;

        final points = geometry.map((node) {
          final n = node as Map<String, dynamic>;
          return LatLng(n['lat'] as double, n['lon'] as double);
        }).toList();

        if (points.first != points.last) {
          points.add(points.first);
        }

        buildings.add(
          BuildingPolygon(
            points: points,
            centroid: computeCentroid(points),
            bounds: BuildingBounds.fromPoints(points),
          ),
        );
      }

      LogService.log(
        'BuildingService.fetchBuildings got ${buildings.length} buildings',
      );
      return buildings;
    } catch (e) {
      LogService.log('BuildingService.fetchBuildings error: $e');
      return [];
    }
  }

  /// Returns true if [point] lies inside any of the [buildings].
  static bool isPointInsideAnyBuilding(
    LatLng point,
    List<BuildingPolygon> buildings,
  ) {
    for (final building in buildings) {
      if (building.bounds.contains(point) &&
          _isPointInPolygon(point, building.points)) {
        return true;
      }
    }
    return false;
  }

  /// If [point] is inside a building, returns the nearest point on the
  /// building's outline, pushed outward by [offsetMeters]. Otherwise returns
  /// the original [point].
  static LatLng adjustPoint(
    LatLng point,
    List<BuildingPolygon> buildings, {
    double offsetMeters = _defaultOffsetMeters,
  }) {
    BuildingPolygon? containingBuilding;
    for (final building in buildings) {
      if (building.bounds.contains(point) &&
          _isPointInPolygon(point, building.points)) {
        containingBuilding = building;
        break;
      }
    }

    if (containingBuilding == null) return point;

    LogService.log(
      'BuildingService.adjustPoint inside building, adjusting (${point.latitude}, ${point.longitude})',
    );

    final nearest = _nearestPointOnPolygon(point, containingBuilding.points);
    // Move from the nearest boundary point outward, in the direction
    // away from the original point. This works for both convex and
    // concave buildings and does not depend on the centroid.
    final bearing = _bearing(point, nearest);
    return const Distance().offset(nearest, offsetMeters, bearing);
  }

  static LatLng computeCentroid(List<LatLng> points) {
    double lat = 0;
    double lng = 0;
    for (final point in points) {
      lat += point.latitude;
      lng += point.longitude;
    }
    return LatLng(lat / points.length, lng / points.length);
  }

  static bool _isPointInPolygon(LatLng point, List<LatLng> polygon) {
    bool inside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final pi = polygon[i];
      final pj = polygon[j];

      final intersect =
          ((pi.longitude > point.longitude) !=
              (pj.longitude > point.longitude)) &&
          (point.latitude <
              (pj.latitude - pi.latitude) *
                      (point.longitude - pi.longitude) /
                      (pj.longitude - pi.longitude) +
                  pi.latitude);

      if (intersect) inside = !inside;
    }
    return inside;
  }

  static LatLng _nearestPointOnPolygon(LatLng point, List<LatLng> polygon) {
    LatLng nearest = polygon.first;
    double nearestDist = double.infinity;

    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[j];
      final b = polygon[i];
      final candidate = _closestPointOnSegment(point, a, b);
      final dist = _distanceMeters(point, candidate);
      if (dist < nearestDist) {
        nearestDist = dist;
        nearest = candidate;
      }
    }

    return nearest;
  }

  static double _distanceMeters(LatLng a, LatLng b) {
    const metersPerDegreeLat = 111320.0;
    final midLat = (a.latitude + b.latitude) / 2 * math.pi / 180;
    final dLat = (b.latitude - a.latitude) * metersPerDegreeLat;
    final dLng =
        (b.longitude - a.longitude) * metersPerDegreeLat * math.cos(midLat);
    return math.sqrt(dLat * dLat + dLng * dLng);
  }

  static LatLng _closestPointOnSegment(LatLng p, LatLng a, LatLng b) {
    final abLat = b.latitude - a.latitude;
    final abLon = b.longitude - a.longitude;

    if (abLat == 0 && abLon == 0) return a;

    final t =
        ((p.latitude - a.latitude) * abLat +
            (p.longitude - a.longitude) * abLon) /
        (abLat * abLat + abLon * abLon);

    final clampedT = t.clamp(0.0, 1.0);
    return LatLng(
      a.latitude + abLat * clampedT,
      a.longitude + abLon * clampedT,
    );
  }

  static double _bearing(LatLng from, LatLng to) {
    final lat1 = from.latitude * math.pi / 180;
    final lat2 = to.latitude * math.pi / 180;
    final dLon = (to.longitude - from.longitude) * math.pi / 180;

    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }
}
