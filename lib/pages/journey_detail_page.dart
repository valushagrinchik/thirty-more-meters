import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
// import 'package:thirty_more_meters/models/achievement_model.dart';
// import 'package:thirty_more_meters/services/achievements/achievement_service.dart';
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
      if (path.isNotEmpty) {
        final bounds = LatLngBounds.fromPoints(path);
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
    final period = _buildPeriod(timestamp);
    final speedKmh = duration.inSeconds > 0
        ? (distanceMeters / duration.inSeconds) * 3.6
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(period, style: Theme.of(context).textTheme.titleLarge),
            Text(dateTime, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: MapWidget(
              mapController: _mapController,
              currentLocation: null,
              pathPoints: pathPoints,
              customMarkers: markers,
            ),
          ),
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 8,
            right: 8,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildInfoPill(context, Icons.timer, _formatDuration(duration)),
                _buildInfoPill(
                  context,
                  Icons.location_on,
                  '${pathPoints.length} ${S.tr('pts')}',
                ),
                _buildInfoPill(
                  context,
                  Icons.straighten,
                  _formatDistance(distanceMeters),
                ),
                _buildInfoPill(context, Icons.speed, _formatSpeed(speedKmh)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPill(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withAlpha(0xE6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  String _formatDateTime(String iso) {
    if (iso.isEmpty) return S.tr('unknownDate');
    final dt = DateTime.parse(iso).toLocal();
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }

  String _buildPeriod(String iso) {
    if (iso.isEmpty) return S.tr('journey');
    final hour = DateTime.parse(iso).toLocal().hour;
    if (hour >= 5 && hour < 12) return S.tr('morningJourney');
    if (hour >= 12 && hour < 17) return S.tr('daylightJourney');
    if (hour >= 17 && hour < 22) return S.tr('eveningJourney');
    return S.tr('nightJourney');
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
    return '${S.tr('distance')}: ${S.formatDistance(meters)}';
  }

  String _formatSpeed(double kmh) {
    return '${S.tr('speed')}: ${kmh.toStringAsFixed(1)} km/h';
  }
}
