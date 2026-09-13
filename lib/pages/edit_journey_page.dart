import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/services/achievement_service.dart';
import 'package:thirty_more_meters/services/save_service.dart';
import 'package:thirty_more_meters/utils/path_metrics.dart';
import 'package:thirty_more_meters/utils/path_simplifier.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';

class EditJourneyPage extends StatefulWidget {
  final List<LatLng> pathPoints;
  final List<LatLng> rawPath;
  final List<MarkerData> markers;
  final List<String> achievements;
  final Duration duration;
  final int? journeyId;
  final String? timestamp;

  const EditJourneyPage({
    super.key,
    required this.pathPoints,
    required this.rawPath,
    required this.markers,
    required this.achievements,
    required this.duration,
    this.journeyId,
    this.timestamp,
  });

  @override
  State<EditJourneyPage> createState() => _EditJourneyPageState();
}

class _EditJourneyPageState extends State<EditJourneyPage> {
  final _mapController = MapController();
  late List<LatLng> _pathPoints;
  late List<LatLng> _rawPath;
  late List<MarkerData> _markers;
  late String _timestamp;
  int? _selectedIndex;
  Offset _dragStart = Offset.zero;
  LatLng? _dragStartPoint;

  @override
  void initState() {
    super.initState();
    _pathPoints = List.of(widget.pathPoints);
    _rawPath = List.of(widget.rawPath);
    _markers = List.of(widget.markers);
    _timestamp = widget.timestamp ?? DateTime.now().toIso8601String();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final points = [..._pathPoints, ..._rawPath];
      if (points.isNotEmpty) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(40),
          ),
        );
      }
    });
  }

  List<Marker> _buildAllMarkers() {
    final userMarkers = _markers.map((m) {
      return Marker(
        point: m.point,
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () => _showMarkerOptions(m),
          child: const Icon(Icons.location_on, color: Colors.orange, size: 32),
        ),
      );
    }).toList();

    final pathMarkers = <Marker>[];
    for (int i = 0; i < _pathPoints.length; i++) {
      pathMarkers.add(_buildPathPointMarker(i, _pathPoints[i]));
    }

    return [...userMarkers, ...pathMarkers];
  }

  void _onMapLongPress(LatLng point) {
    if (_pathPoints.isEmpty) {
      setState(() => _pathPoints.add(point));
      return;
    }

    if (_pathPoints.length == 1) {
      setState(() => _pathPoints.add(point));
      return;
    }

    var bestIndex = 0;
    var bestDist = double.infinity;
    LatLng? bestPoint;

    for (int i = 0; i < _pathPoints.length - 1; i++) {
      final a = _pathPoints[i];
      final b = _pathPoints[i + 1];
      final closest = _closestPointOnSegment(point, a, b);
      final dist = const Distance().distance(point, closest);
      if (dist < bestDist) {
        bestDist = dist;
        bestIndex = i;
        bestPoint = closest;
      }
    }

    if (bestPoint != null) {
      setState(() => _pathPoints.insert(bestIndex + 1, bestPoint!));
    }
  }

  LatLng _closestPointOnSegment(LatLng p, LatLng a, LatLng b) {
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

  Marker _buildPathPointMarker(int index, LatLng point) {
    final isSelected = _selectedIndex == index;
    final dotSize = isSelected ? 20.0 : 12.0;
    return Marker(
      point: point,
      width: 40,
      height: 40,
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = index),
        onPanStart: (details) {
          _dragStart = details.globalPosition;
          _dragStartPoint = point;
        },
        onPanUpdate: (details) {
          if (_dragStartPoint == null) return;
          final delta = details.globalPosition - _dragStart;
          final camera = _mapController.camera;
          final startScreen = camera.latLngToScreenPoint(_dragStartPoint!);
          final newScreen = math.Point<double>(
            startScreen.x + delta.dx,
            startScreen.y + delta.dy,
          );
          final layerPoint = math.Point<double>(
            newScreen.x + camera.pixelOrigin.x.toDouble(),
            newScreen.y + camera.pixelOrigin.y.toDouble(),
          );
          final newLatLng = camera.unproject(layerPoint);
          setState(() {
            _pathPoints[index] = newLatLng;
            _selectedIndex = index;
          });
        },
        child: Center(
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: isSelected ? Colors.red : Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ),
    );
  }

  void _simplify() {
    setState(() {
      _pathPoints = PathSimplifier.simplify(_pathPoints, epsilon: 5.0);
      if (_selectedIndex != null && _selectedIndex! >= _pathPoints.length) {
        _selectedIndex = null;
      }
    });
  }

  Future<void> _save() async {
    final distanceMeters = PathMetrics.totalDistance(_pathPoints);
    final achievements = List<String>.of(widget.achievements);
    if (!achievements.contains('journey_end')) {
      achievements.add('journey_end');
    }

    final bool saved;
    if (widget.journeyId != null) {
      saved = await SaveService.updateJourney(
        widget.journeyId!,
        timestamp: _timestamp,
        pathPoints: _pathPoints,
        rawPath: _rawPath,
        duration: widget.duration,
        distanceMeters: distanceMeters,
        markers: _markers,
        achievements: achievements,
      );
    } else {
      saved = await SaveService.saveJourney(
        pathPoints: _pathPoints,
        rawPath: _rawPath,
        duration: widget.duration,
        distanceMeters: distanceMeters,
        markers: _markers,
        achievements: achievements,
      );
    }

    if (mounted) {
      Navigator.pop(context, saved);
    }
  }

  void _deleteSelected() {
    if (_selectedIndex == null) return;
    setState(() {
      _pathPoints.removeAt(_selectedIndex!);
      _selectedIndex = null;
    });
  }

  void _showMarkerOptions(MarkerData marker) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Marker'),
        content: Text(marker.label),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() => _markers.remove(marker));
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.journeyId != null ? 'Edit Journey' : 'Save Journey'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, false),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.black87),
            onPressed: _selectedIndex != null ? _deleteSelected : null,
          ),
          IconButton(
            icon: const Icon(Icons.straighten, color: Colors.black87),
            onPressed: _simplify,
            tooltip: 'Simplify',
          ),
          IconButton(
            icon: const Icon(Icons.save, color: Colors.black87),
            onPressed: _save,
            tooltip: 'Save',
          ),
        ],
      ),
      body: Stack(
        children: [
          MapWidget(
            mapController: _mapController,
            currentLocation: _pathPoints.isNotEmpty ? _pathPoints.first : null,
            pathPoints: _pathPoints,
            rawPath: _rawPath,
            customMarkers: _buildAllMarkers(),
            onMapLongPress: _onMapLongPress,
            interactiveFlags:
                InteractiveFlag.pinchMove |
                InteractiveFlag.pinchZoom |
                InteractiveFlag.doubleTapZoom |
                InteractiveFlag.scrollWheelZoom,
            achievementService: AchievementService(),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Distance: ${_formatDistance(PathMetrics.totalDistance(_pathPoints))}  ·  Long press the blue line to add a point',
                style: const TextStyle(fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return '${meters.toStringAsFixed(0)} m';
  }
}
