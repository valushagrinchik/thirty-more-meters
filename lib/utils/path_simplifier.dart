import 'package:latlong2/latlong.dart';

class PathSimplifier {
  /// Simplifies a polyline using the Ramer-Douglas-Peucker algorithm.
  /// [epsilon] is the distance threshold in meters.
  static List<LatLng> simplify(List<LatLng> points, {double epsilon = 5.0}) {
    if (points.length <= 2) return List.of(points);

    final result = _rdp(points, 0, points.length - 1, epsilon, {});
    return result;
  }

  static List<LatLng> _rdp(
    List<LatLng> points,
    int start,
    int end,
    double epsilon,
    Set<int> keep,
  ) {
    keep.add(start);
    keep.add(end);

    var maxDist = 0.0;
    var index = start;

    for (int i = start + 1; i < end; i++) {
      final dist = _perpendicularDistance(
        points[i],
        points[start],
        points[end],
      );
      if (dist > maxDist) {
        maxDist = dist;
        index = i;
      }
    }

    if (maxDist > epsilon) {
      _rdp(points, start, index, epsilon, keep);
      _rdp(points, index, end, epsilon, keep);
    }

    final kept = keep.toList()..sort();
    return kept.map((i) => points[i]).toList();
  }

  static double _perpendicularDistance(LatLng p, LatLng a, LatLng b) {
    if (a == b) {
      return const Distance().distance(p, a);
    }
    final closest = _closestPointOnSegment(p, a, b);
    return const Distance().distance(p, closest);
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
