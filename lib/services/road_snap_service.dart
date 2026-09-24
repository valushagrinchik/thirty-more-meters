import 'dart:convert';
import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:thirty_more_meters/services/log_service.dart';

/// Axis-aligned bounding box for a [RoadSegment].
class RoadBounds {
  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;

  const RoadBounds({
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
  });

  factory RoadBounds.fromPoints(List<LatLng> points) {
    var minLat = double.infinity;
    var maxLat = -double.infinity;
    var minLng = double.infinity;
    var maxLng = -double.infinity;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    return RoadBounds(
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

  /// Returns `true` when [point] may be within [distanceMeters] of any point
  /// inside this bounding box.
  bool isNear(LatLng point, double distanceMeters) {
    if (contains(point)) return true;
    const metersPerDegreeLat = 111320.0;
    final latMargin = distanceMeters / metersPerDegreeLat;
    final lngMargin =
        distanceMeters /
        (metersPerDegreeLat * math.cos(point.latitude * math.pi / 180));
    return point.latitude >= minLat - latMargin &&
        point.latitude <= maxLat + latMargin &&
        point.longitude >= minLng - lngMargin &&
        point.longitude <= maxLng + lngMargin;
  }
}

/// A pedestrian/road segment fetched from OpenStreetMap.
class RoadSegment {
  final List<LatLng> points;
  final String? type;
  final RoadBounds bounds;

  RoadSegment({required this.points, this.type})
    : bounds = RoadBounds.fromPoints(points);
}

/// Snaps GPS points to nearby pedestrian ways (footways, sidewalks, paths, etc.)
/// using the Overpass API.
class RoadSnapService {
  static const String _overpassUrl = 'https://overpass-api.de/api/interpreter';
  static const double _defaultRadiusMeters = 50.0;
  static const double _defaultThresholdMeters = 20.0;

  /// Fetches pedestrian ways around [center].
  /// Includes `footway`, `path`, `pedestrian`, `sidewalk`, `track`, `steps`
  /// and `cycleway` (when tagged as a walking path too).
  static Future<List<RoadSegment>> fetchNearbyWays(
    LatLng center, {
    double radiusMeters = _defaultRadiusMeters,
  }) async {
    // Overpass regex for common pedestrian-friendly highway types.
    final query =
        '[out:json]; way["highway"~"^(footway|path|pedestrian|sidewalk|track|steps|cycleway)\$"](around:$radiusMeters,${center.latitude},${center.longitude}); out geom;';

    LogService.log(
      'RoadSnapService.fetchNearbyWays center=(${center.latitude}, ${center.longitude}) radius=$radiusMeters',
    );

    try {
      final response = await http.post(
        Uri.parse(_overpassUrl),
        body: {'data': query},
        headers: {'User-Agent': 'ThirtyMoreMeters/1.0 (Flutter app)'},
      );

      if (response.statusCode != 200) {
        LogService.log(
          'RoadSnapService.fetchNearbyWays HTTP ${response.statusCode}',
        );
        return [];
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = data['elements'] as List<dynamic>? ?? [];
      final roads = <RoadSegment>[];

      for (final element in elements) {
        if (element is! Map<String, dynamic>) continue;
        if (element['type'] != 'way') continue;

        final geometry = element['geometry'] as List<dynamic>?;
        if (geometry == null || geometry.isEmpty) continue;

        final points = geometry.map((node) {
          final n = node as Map<String, dynamic>;
          return LatLng(n['lat'] as double, n['lon'] as double);
        }).toList();

        roads.add(
          RoadSegment(
            points: points,
            type: element['tags']?['highway'] as String?,
          ),
        );
      }

      LogService.log(
        'RoadSnapService.fetchNearbyWays got ${roads.length} roads',
      );
      return roads;
    } catch (e) {
      LogService.log('RoadSnapService.fetchNearbyWays error: $e');
      return [];
    }
  }

  /// Snaps [point] to the nearest pedestrian way if it is within
  /// [thresholdMeters] of any road segment. Returns `null` when no road
  /// is close enough, allowing the raw point to be used.
  static LatLng? snapPoint(
    LatLng point,
    List<RoadSegment> roads, {
    double thresholdMeters = _defaultThresholdMeters,
  }) {
    LatLng? bestPoint;
    double bestDist = thresholdMeters;

    for (final road in roads) {
      // Skip roads whose bounding box is already farther than the current
      // best snap distance — none of their points can win.
      if (!road.bounds.isNear(point, bestDist)) continue;

      for (int i = 0; i < road.points.length - 1; i++) {
        final a = road.points[i];
        final b = road.points[i + 1];
        final candidate = _closestPointOnSegment(point, a, b);
        final dist = _distanceMeters(point, candidate);
        if (dist < bestDist) {
          bestDist = dist;
          bestPoint = candidate;
        }
      }
    }

    return bestPoint;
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
}
