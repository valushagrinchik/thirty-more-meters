import 'package:latlong2/latlong.dart';

class RoutingService {
  /// Returns the raw end point so the tracked path follows the user's actual
  /// GPS locations instead of being snapped to roads/buildings.
  Future<List<LatLng>> getRoutePoints(LatLng start, LatLng end) async {
    // The [start] point is already present in the tracked path, so only the
    // [end] point is appended. This keeps the polyline as a direct GPS trace.
    return [end];
  }
}
