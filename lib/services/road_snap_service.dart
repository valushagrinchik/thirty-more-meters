import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;

/// A pedestrian/road segment fetched from OpenStreetMap.
class RoadSegment {
  final List<LatLng> points;
  final String? type;

  const RoadSegment({required this.points, this.type});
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

    try {
      final response = await http.post(
        Uri.parse(_overpassUrl),
        body: {'data': query},
        headers: {'User-Agent': 'ThirtyMoreMeters/1.0 (Flutter app)'},
      );

      if (response.statusCode != 200) return [];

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

      return roads;
    } catch (e) {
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
      for (int i = 0; i < road.points.length - 1; i++) {
        final a = road.points[i];
        final b = road.points[i + 1];
        final candidate = _closestPointOnSegment(point, a, b);
        final dist = const Distance().distance(point, candidate);
        if (dist < bestDist) {
          bestDist = dist;
          bestPoint = candidate;
        }
      }
    }

    return bestPoint;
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
