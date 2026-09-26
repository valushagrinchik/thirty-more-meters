import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomePoint {
  final LatLng point;
  final double radiusMeters;

  const HomePoint({required this.point, this.radiusMeters = 500.0});
}

class HomeService {
  static const String _pointKey = 'home_point';
  static const String _radiusKey = 'home_radius_meters';

  static Future<HomePoint?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_pointKey);
    if (json == null || json.isEmpty) return null;
    try {
      final parts = json.split(',');
      final lat = double.parse(parts[0]);
      final lng = double.parse(parts[1]);
      final radius = prefs.getDouble(_radiusKey) ?? 500.0;
      return HomePoint(point: LatLng(lat, lng), radiusMeters: radius);
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(LatLng point, {double radiusMeters = 500.0}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pointKey, '${point.latitude},${point.longitude}');
    await prefs.setDouble(_radiusKey, radiusMeters);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pointKey);
    await prefs.remove(_radiusKey);
  }
}
