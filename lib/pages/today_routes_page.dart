import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';
import 'package:thirty_more_meters/utils/path_metrics.dart';
import 'package:thirty_more_meters/utils/route_novelty.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';

/// Map showing the selected day's routes highlighted over all past routes.
class TodayRoutesPage extends StatefulWidget {
  final DateTime date;

  const TodayRoutesPage({super.key, required this.date});

  @override
  State<TodayRoutesPage> createState() => _TodayRoutesPageState();
}

class _TodayRoutesPageState extends State<TodayRoutesPage> {
  final _mapController = MapController();
  bool _hasFittedMap = false;
  bool _showBaseMap = true;
  LatLngBounds? _routeBounds;

  int _fitAttempts = 0;

  void _onMapReady() {
    if (_hasFittedMap || _routeBounds == null) return;
    _hasFittedMap = true;
    _fitMapBounds(_routeBounds!);
  }

  void _fitMapBounds(LatLngBounds bounds) {
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: _expandBounds(bounds),
          padding: const EdgeInsets.all(48),
          maxZoom: 17,
        ),
      );
      _fitAttempts = 0;
    } catch (_) {
      // Camera may move while the map is not ready — retry with backoff.
      if (_fitAttempts++ < 10 && mounted) {
        Future.delayed(Duration(milliseconds: 150 * _fitAttempts), () {
          if (mounted) _fitMapBounds(bounds);
        });
      }
    }
  }

  /// Expands near-degenerate bounds so a tiny route cannot produce a
  /// broken zoom level.
  LatLngBounds _expandBounds(LatLngBounds bounds) {
    final sw = bounds.southWest;
    final ne = bounds.northEast;
    if (ne.latitude - sw.latitude >= 0.001 &&
        ne.longitude - sw.longitude >= 0.001) {
      return bounds;
    }
    return LatLngBounds.fromPoints([
      LatLng(sw.latitude - 0.001, sw.longitude - 0.001),
      LatLng(ne.latitude + 0.001, ne.longitude + 0.001),
    ]);
  }

  void _toggleBaseMap() {
    setState(() => _showBaseMap = !_showBaseMap);
    final bounds = _routeBounds;
    if (bounds == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitMapBounds(bounds));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: SaveService.loadJourneys(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final journeys = snapshot.data ?? [];
          if (journeys.isEmpty) {
            return Center(child: Text(S.tr('noJourneys')));
          }

          final day = widget.date;
          final dayStart = DateTime(day.year, day.month, day.day);
          final dayEnd = dayStart.add(const Duration(days: 1));
          bool isToday(Map<String, dynamic> j) {
            final dt = DateTime.tryParse(
              j['timestamp'] as String? ?? '',
            )?.toLocal();
            return dt != null && !dt.isBefore(dayStart) && dt.isBefore(dayEnd);
          }

          final today = journeys.where(isToday).toList();
          final past = journeys.where((j) {
            final dt = DateTime.tryParse(
              j['timestamp'] as String? ?? '',
            )?.toLocal();
            return dt != null && dt.isBefore(dayStart);
          }).toList();

          final pastPoints = past.expand(_points).toList();
          final pathSegments = <PathSegment>[
            for (final j in past)
              PathSegment(
                points: _points(j),
                color: _lighten(scheme.primary, 0.35),
              ),
          ];
          for (final j in today) {
            final pts = _points(j);
            final flags = RouteNovelty.noveltyFlags(pts, pastPoints);
            if (flags.isEmpty) continue;
            var runStart = 0;
            for (var i = 1; i <= flags.length; i++) {
              if (i == flags.length || flags[i] != flags[runStart]) {
                pathSegments.add(
                  PathSegment(
                    strokeWidth: flags[runStart] ? 4.0 : 1.5,
                    points: pts.sublist(runStart, i + 1),
                    color: scheme.primary,
                  ),
                );
                runStart = i;
              }
            }
          }

          final allPoints = journeys.expand((j) => _points(j)).toList();
          if (allPoints.isNotEmpty) {
            _routeBounds = LatLngBounds.fromPoints(allPoints);
          }

          final dayMeters = today.fold<double>(
            0,
            (sum, j) => sum + _journeyDistance(j),
          );
          final newMeters = RouteNovelty.newMeters(
            today.expand(_points).toList(),
            past.expand(_points).toList(),
          );
          final newPct = dayMeters > 0
              ? (newMeters / dayMeters * 100).round()
              : 0;

          Widget mapButton(IconData icon, VoidCallback onPressed, String tip) {
            return Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              color: scheme.surface,
              child: IconButton(
                icon: Icon(icon, color: scheme.primary),
                tooltip: tip,
                onPressed: onPressed,
              ),
            );
          }

          final top = MediaQuery.of(context).padding.top + 16;

          return Stack(
            children: [
              Positioned.fill(
                child: MapWidget(
                  mapController: _mapController,
                  currentLocation: null,
                  showBaseMap: _showBaseMap,
                  onMapReady: _onMapReady,
                  initialCameraFit: _routeBounds == null
                      ? null
                      : CameraFit.bounds(
                          bounds: _expandBounds(_routeBounds!),
                          padding: const EdgeInsets.all(48),
                          maxZoom: 17,
                        ),
                  pathSegments: pathSegments,
                  customMarkers: const [],
                  interactiveFlags:
                      InteractiveFlag.pinchZoom |
                      InteractiveFlag.drag |
                      InteractiveFlag.doubleTapZoom,
                ),
              ),
              Positioned(
                top: top,
                left: 16,
                child: mapButton(
                  Icons.arrow_back,
                  () => Navigator.of(context).pop(),
                  S.tr('back'),
                ),
              ),
              Positioned(
                top: top,
                right: 16,
                child: mapButton(
                  _showBaseMap ? Icons.map : Icons.map_outlined,
                  _toggleBaseMap,
                  S.tr('toggleMap'),
                ),
              ),
              Positioned(
                bottom: MediaQuery.of(context).padding.bottom + 16,
                left: 16,
                right: 16,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface.withAlpha(0xE6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${S.formatDistance(newMeters)} '
                      '${S.tr('newRoute')} ($newPct%)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  double _journeyDistance(Map<String, dynamic> journey) {
    final stored = (journey['distanceMeters'] as num?)?.toDouble() ?? 0;
    if (stored > 0) return stored;
    return PathMetrics.totalDistance(_points(journey));
  }

  List<LatLng> _points(Map<String, dynamic> journey) {
    final raw = journey['pathPoints'] as List<dynamic>? ?? [];
    final points = raw.map((p) {
      final point = p as Map<String, dynamic>;
      return LatLng(
        (point['lat'] as num).toDouble(),
        (point['lng'] as num).toDouble(),
      );
    }).toList();
    if (points.isEmpty) {
      final fallback = journey['rawPath'] as List<dynamic>? ?? [];
      return fallback.map((p) {
        final point = p as Map<String, dynamic>;
        return LatLng(
          (point['lat'] as num).toDouble(),
          (point['lng'] as num).toDouble(),
        );
      }).toList();
    }
    return points;
  }
}
