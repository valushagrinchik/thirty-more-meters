import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/services/map/building_service.dart';

void main() {
  test(
    'inspect fetchBuildings result for a sample point',
    () async {
      // Change this point to whatever you want to inspect.
      const point = LatLng(53.93479611569542, 27.533395511617712); // Home
      const radius = 200.0;

      try {
        final buildings = await BuildingService.fetchBuildings(
          point,
          radiusMeters: radius,
        );

        print('Fetched ${buildings.length} buildings around $point (radius $radius m)');

        for (var i = 0; i < buildings.length && i < 5; i++) {
          final b = buildings[i];
          print('Building $i:');
          print('  points: ${b.points.length}');
          print('  centroid: ${b.centroid.latitude}, ${b.centroid.longitude}');
          print('  first point: ${b.points.first.latitude}, ${b.points.first.longitude}');
          print('  last point: ${b.points.last.latitude}, ${b.points.last.longitude}');
        }

        if (buildings.isNotEmpty) {
          final inside = BuildingService.isPointInsideAnyBuilding(point, buildings);
          print('Is sample point inside any fetched building? $inside');
        }
      } catch (e) {
        print('Error fetching buildings: $e');
      }
    },
    tags: 'integration',
  );
}
