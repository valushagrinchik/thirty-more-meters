import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
// import 'package:thirty_more_meters/models/achievement_model.dart';
// import 'package:thirty_more_meters/services/achievement_service.dart';
import 'package:thirty_more_meters/utils/path_metrics.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';

class JourneyDetailPage extends StatefulWidget {
  final Map<String, dynamic> journey;

  const JourneyDetailPage({super.key, required this.journey});

  @override
  State<JourneyDetailPage> createState() => _JourneyDetailPageState();
}

class _JourneyDetailPageState extends State<JourneyDetailPage> {
  final _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final path = _decodePath();
      final rawPath = _decodeRawPath();
      final points = [...path, ...rawPath];
      if (points.isNotEmpty) {
        final bounds = LatLngBounds.fromPoints(points);
        _mapController.fitCamera(
          CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(40)),
        );
      }
    });
  }

  List<LatLng> _decodePath() {
    final points = widget.journey['pathPoints'] as List<dynamic>? ?? [];
    return points.map((p) {
      final point = p as Map<String, dynamic>;
      return LatLng(point['lat'] as double, point['lng'] as double);
    }).toList();
  }

  List<LatLng> _decodeRawPath() {
    final points = widget.journey['rawPath'] as List<dynamic>? ?? [];
    return points.map((p) {
      final point = p as Map<String, dynamic>;
      return LatLng(point['lat'] as double, point['lng'] as double);
    }).toList();
  }

  List<Marker> _decodeMarkers() {
    final markers = widget.journey['markers'] as List<dynamic>? ?? [];
    return markers.map((m) {
      final marker = m as Map<String, dynamic>;
      final point = LatLng(marker['lat'] as double, marker['lng'] as double);
      final label = marker['label'] as String? ?? '';
      return Marker(
        point: point,
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(label)));
          },
          child: const Icon(Icons.location_on, color: Colors.orange, size: 32),
        ),
      );
    }).toList();
  }

  // List<String> _decodeAchievements() {
  //   final achievements = widget.journey['achievements'] as List<dynamic>? ?? [];
  //   return achievements.cast<String>();
  // }

  @override
  Widget build(BuildContext context) {
    final pathPoints = _decodePath();
    final rawPath = _decodeRawPath();
    final markers = _decodeMarkers();
    // final achievements = _decodeAchievements();
    final duration = Duration(
      seconds: widget.journey['durationSeconds'] as int? ?? 0,
    );
    final storedDistance = widget.journey['distanceMeters'] as double? ?? 0;
    final distanceMeters = storedDistance > 0
        ? storedDistance
        : PathMetrics.totalDistance(pathPoints);
    final timestamp = widget.journey['timestamp'] as String? ?? '';
    final dateTime = _formatDateTime(timestamp);

    return Scaffold(
      appBar: AppBar(title: const Text('Journey')),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MapWidget(
              mapController: _mapController,
              currentLocation: pathPoints.isNotEmpty ? pathPoints.first : null,
              pathPoints: pathPoints,
              rawPath: rawPath,
              customMarkers: markers,
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateTime,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.timer,
                    text: 'Duration: ${_formatDuration(duration)}',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.location_on,
                    text: '${pathPoints.length} route points',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.straighten,
                    text: _formatDistance(distanceMeters),
                  ),
                  // const SizedBox(height: 12),
                  // Text(
                  //   'Achievements',
                  //   style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  //     fontWeight: FontWeight.bold,
                  //   ),
                  // ),
                  // const SizedBox(height: 4),
                  // if (achievements.isEmpty)
                  //   const Text('No achievements earned'),
                  // if (achievements.isNotEmpty)
                  //   Wrap(
                  //     spacing: 8,
                  //     runSpacing: 4,
                  //     children: achievements.map((id) {
                  //       final achievement = AchievementModel.getById(id);
                  //       final title = achievement?.title ?? id;
                  //       return Chip(
                  //         avatar: Icon(
                  //           achievement?.icon ?? Icons.emoji_events,
                  //           color: achievement?.color ?? Colors.amber,
                  //           size: 18,
                  //         ),
                  //         label: Text(
                  //           title,
                  //           style: const TextStyle(fontSize: 12),
                  //         ),
                  //         backgroundColor: (achievement?.color ?? Colors.amber)
                  //             .withOpacity(0.1),
                  //         side: BorderSide(
                  //           color: achievement?.color ?? Colors.amber,
                  //         ),
                  //         padding: EdgeInsets.zero,
                  //         materialTapTargetSize:
                  //             MaterialTapTargetSize.shrinkWrap,
                  //       );
                  //     }).toList(),
                  //   ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String iso) {
    if (iso.isEmpty) return 'Unknown date';
    final dt = DateTime.parse(iso).toLocal();
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return 'Distance: ${(meters / 1000).toStringAsFixed(2)} km';
    }
    return 'Distance: ${meters.toStringAsFixed(0)} m';
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}
