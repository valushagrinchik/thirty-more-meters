import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_more_meters/services/building_service.dart';
import 'package:thirty_more_meters/services/log_service.dart';
import 'package:thirty_more_meters/services/road_snap_service.dart';

class _Cache<T> {
  final LatLng center;
  final List<T> items;
  final DateTime savedAt;

  _Cache({required this.center, required this.items, required this.savedAt});

  bool isValidFor(
    LatLng location, {
    required double maxDistanceMeters,
    required Duration maxAge,
  }) {
    final age = DateTime.now().difference(savedAt);
    if (age > maxAge) return false;
    final distance = const Distance().distance(center, location);
    return distance <= maxDistanceMeters;
  }
}

class OsmCacheService {
  static const String _buildingsKey = 'osm_buildings_cache_v1';
  static const String _roadsKey = 'osm_roads_cache_v1';
  static const double _maxDistanceMeters = 100.0;
  static const Duration _maxAge = Duration(days: 7);

  static Future<void> saveBuildings(
    LatLng center,
    List<BuildingPolygon> buildings, {
    double radiusMeters = _maxDistanceMeters,
  }) async {
    if (buildings.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final data = <String, dynamic>{
      'lat': center.latitude,
      'lng': center.longitude,
      'radiusMeters': radiusMeters,
      'savedAt': DateTime.now().toIso8601String(),
      'buildings': buildings.map((b) => _buildingToJson(b)).toList(),
    };
    await prefs.setString(_buildingsKey, jsonEncode(data));
    LogService.log(
      'OsmCacheService.saveBuildings ${buildings.length} items center=(${center.latitude}, ${center.longitude}) radius=$radiusMeters',
    );
  }

  static Future<List<BuildingPolygon>?> loadBuildings(LatLng location) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_buildingsKey);
    if (json == null || json.isEmpty) {
      LogService.log('OsmCacheService.loadBuildings miss (empty)');
      return null;
    }
    try {
      final data = jsonDecode(json) as Map<String, dynamic>;
      final center = LatLng(data['lat'] as double, data['lng'] as double);
      final radius =
          (data['radiusMeters'] as num?)?.toDouble() ?? _maxDistanceMeters;
      final items = (data['buildings'] as List<dynamic>)
          .map((e) => _buildingFromJson(e as Map<String, dynamic>))
          .toList();
      final cache = _Cache<BuildingPolygon>(
        center: center,
        items: items,
        savedAt: DateTime.parse(data['savedAt'] as String),
      );
      final valid = cache.isValidFor(
        location,
        maxDistanceMeters: radius,
        maxAge: _maxAge,
      );
      LogService.log(
        'OsmCacheService.loadBuildings ${valid ? 'hit' : 'invalid'} ${items.length} items radius=$radius',
      );
      return valid ? cache.items : null;
    } catch (e) {
      LogService.log('OsmCacheService.loadBuildings error: $e');
      return null;
    }
  }

  static Future<void> saveRoads(
    LatLng center,
    List<RoadSegment> roads, {
    double radiusMeters = _maxDistanceMeters,
  }) async {
    if (roads.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final data = <String, dynamic>{
      'lat': center.latitude,
      'lng': center.longitude,
      'radiusMeters': radiusMeters,
      'savedAt': DateTime.now().toIso8601String(),
      'roads': roads.map((r) => _roadToJson(r)).toList(),
    };
    await prefs.setString(_roadsKey, jsonEncode(data));
    LogService.log(
      'OsmCacheService.saveRoads ${roads.length} items center=(${center.latitude}, ${center.longitude}) radius=$radiusMeters',
    );
  }

  static Future<List<RoadSegment>?> loadRoads(LatLng location) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_roadsKey);
    if (json == null || json.isEmpty) {
      LogService.log('OsmCacheService.loadRoads miss (empty)');
      return null;
    }
    try {
      final data = jsonDecode(json) as Map<String, dynamic>;
      final center = LatLng(data['lat'] as double, data['lng'] as double);
      final radius =
          (data['radiusMeters'] as num?)?.toDouble() ?? _maxDistanceMeters;
      final items = (data['roads'] as List<dynamic>)
          .map((e) => _roadFromJson(e as Map<String, dynamic>))
          .toList();
      final cache = _Cache<RoadSegment>(
        center: center,
        items: items,
        savedAt: DateTime.parse(data['savedAt'] as String),
      );
      final valid = cache.isValidFor(
        location,
        maxDistanceMeters: radius,
        maxAge: _maxAge,
      );
      LogService.log(
        'OsmCacheService.loadRoads ${valid ? 'hit' : 'invalid'} ${items.length} items radius=$radius',
      );
      return valid ? cache.items : null;
    } catch (e) {
      LogService.log('OsmCacheService.loadRoads error: $e');
      return null;
    }
  }

  static Map<String, dynamic> _buildingToJson(BuildingPolygon building) {
    return {
      'points': building.points
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
    };
  }

  static BuildingPolygon _buildingFromJson(Map<String, dynamic> json) {
    final points = (json['points'] as List<dynamic>)
        .map((n) => LatLng(n['lat'] as double, n['lng'] as double))
        .toList();
    final centroid = BuildingService.computeCentroid(points);
    return BuildingPolygon(
      points: points,
      centroid: centroid,
      bounds: BuildingBounds.fromPoints(points),
    );
  }

  static Map<String, dynamic> _roadToJson(RoadSegment road) {
    return {
      'points': road.points
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
      'type': road.type,
    };
  }

  static RoadSegment _roadFromJson(Map<String, dynamic> json) {
    final points = (json['points'] as List<dynamic>)
        .map((n) => LatLng(n['lat'] as double, n['lng'] as double))
        .toList();
    return RoadSegment(points: points, type: json['type'] as String?);
  }
}
