import 'package:latlong2/latlong.dart';

class PathMetrics {
  /// Total length of [path] in meters.
  static double totalDistance(List<LatLng> path) {
    if (path.length < 2) return 0.0;

    double distance = 0.0;
    for (int i = 0; i < path.length - 1; i++) {
      distance += const Distance().distance(path[i], path[i + 1]);
    }
    return distance;
  }
}
