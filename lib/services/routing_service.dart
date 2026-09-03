import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class RoutingService {
  Future<List<LatLng>> getRoutePoints(LatLng start, LatLng end) async {
    try {
      // Using OSRM for pedestrian-friendly routing
      final url = 'https://router.project-osrm.org/route/v1/foot/'
          '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
          '?overview=full&geometries=geojson&steps=true';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          if (route['geometry'] != null && route['geometry']['coordinates'] != null) {
            final coordinates = route['geometry']['coordinates'] as List;
            
            return coordinates.map((coord) {
              return LatLng(coord[1], coord[0]); // Note: OSRM returns [lon, lat]
            }).toList();
          }
        }
      }
    } catch (e) {
      // Fallback to straight line if routing fails
      return [start, end];
    }
    
    return [start, end]; // Fallback
  }
}
