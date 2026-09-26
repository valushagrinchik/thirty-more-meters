import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';

class DraftJourney {
  final List<LatLng> pathPoints;
  final List<LatLng> rawPathPoints;
  final List<MarkerData> markers;
  final Duration duration;
  final bool snapToRoads;

  DraftJourney({
    required this.pathPoints,
    required this.rawPathPoints,
    required this.markers,
    required this.duration,
    required this.snapToRoads,
  });
}

class DraftService {
  static const String _key = 'draft_journey';

  static Future<void> save({
    required List<LatLng> pathPoints,
    required List<LatLng> rawPathPoints,
    required List<MarkerData> markers,
    required Duration duration,
    required bool snapToRoads,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'pathPoints': _encodePoints(pathPoints),
      'rawPathPoints': _encodePoints(rawPathPoints),
      'markers': markers
          .map(
            (m) => {
              'lat': m.point.latitude,
              'lng': m.point.longitude,
              'label': m.label,
            },
          )
          .toList(),
      'durationSeconds': duration.inSeconds,
      'snapToRoads': snapToRoads,
    };
    await prefs.setString(_key, jsonEncode(data));
  }

  static Future<DraftJourney?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null || json.isEmpty) return null;

    try {
      final data = jsonDecode(json) as Map<String, dynamic>;
      return DraftJourney(
        pathPoints: _decodePoints(data['pathPoints'] as List<dynamic>),
        rawPathPoints: _decodePoints(data['rawPathPoints'] as List<dynamic>),
        markers: (data['markers'] as List<dynamic>)
            .map(
              (m) => MarkerData(
                point: LatLng(m['lat'] as double, m['lng'] as double),
                label: m['label'] as String,
              ),
            )
            .toList(),
        duration: Duration(seconds: data['durationSeconds'] as int),
        snapToRoads: data['snapToRoads'] as bool? ?? true,
      );
    } catch (_) {
      await clear();
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  static List<Map<String, double>> _encodePoints(List<LatLng> points) {
    return points.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList();
  }

  static List<LatLng> _decodePoints(List<dynamic> points) {
    return points
        .map(
          (p) => LatLng(
            (p as Map<String, dynamic>)['lat'] as double,
            p['lng'] as double,
          ),
        )
        .toList();
  }
}
