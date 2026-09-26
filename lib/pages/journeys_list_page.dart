import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:thirty_more_meters/l10n/app_strings.dart';
import 'package:thirty_more_meters/pages/all_journeys_list_page.dart';
import 'package:thirty_more_meters/services/storage/save_service.dart';
import 'package:thirty_more_meters/utils/path_metrics.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';

class JourneysListPage extends StatefulWidget {
  final VoidCallback? onBack;

  const JourneysListPage({super.key, this.onBack});

  @override
  State<JourneysListPage> createState() => _JourneysListPageState();
}

enum _JourneyFilter { day, week, month }

enum _PeriodFilter { morning, evening }

class _JourneysListPageState extends State<JourneysListPage> {
  late Future<List<Map<String, dynamic>>> _journeysFuture;
  final _mapController = MapController();
  final _filterNotifier = ValueNotifier<_JourneyFilter>(_JourneyFilter.day);
  final _periodNotifier = ValueNotifier<Set<_PeriodFilter>>({});
  bool _hasFittedMap = false;

  @override
  void initState() {
    super.initState();
    _journeysFuture = SaveService.loadJourneys();
  }

  void _reload() {
    setState(() {
      _hasFittedMap = false;
      _fitAttempts = 0;
      _journeysFuture = SaveService.loadJourneys();
    });
  }

  @override
  void dispose() {
    _filterNotifier.dispose();
    _periodNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _journeysFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final journeys = snapshot.data ?? [];
          if (journeys.isEmpty) {
            return Center(child: Text(S.tr('noJourneys')));
          }

          return ValueListenableBuilder<_JourneyFilter>(
            valueListenable: _filterNotifier,
            builder: (context, filter, _) {
              return ValueListenableBuilder<Set<_PeriodFilter>>(
                valueListenable: _periodNotifier,
                builder: (context, period, _) {
                  final filtered = _filterByPeriod(
                    _filterJourneys(journeys, filter),
                    period,
                  );
                  final scheme = Theme.of(context).colorScheme;
                  final pathSegments = _buildPathSegments(filtered, scheme);
                  final markers = _combinedMarkers(filtered);

                  final dayFiltered = _filterJourneys(
                    journeys,
                    _JourneyFilter.day,
                  );
                  final weekFiltered = _filterJourneys(
                    journeys,
                    _JourneyFilter.week,
                  );
                  final monthFiltered = _filterJourneys(
                    journeys,
                    _JourneyFilter.month,
                  );
                  final centers = [
                    _centerOf(dayFiltered),
                    _centerOf(weekFiltered),
                    _centerOf(monthFiltered),
                  ].whereType<LatLng>().toList();

                  final allPoints = <LatLng>[
                    ...dayFiltered.expand(
                      (j) => _decodePoints(j['pathPoints']),
                    ),
                    ...dayFiltered.expand((j) => _decodePoints(j['rawPath'])),
                    ...weekFiltered.expand(
                      (j) => _decodePoints(j['pathPoints']),
                    ),
                    ...weekFiltered.expand((j) => _decodePoints(j['rawPath'])),
                    ...monthFiltered.expand(
                      (j) => _decodePoints(j['pathPoints']),
                    ),
                    ...monthFiltered.expand((j) => _decodePoints(j['rawPath'])),
                  ];

                  if (centers.isNotEmpty &&
                      allPoints.isNotEmpty &&
                      !_hasFittedMap) {
                    final avgCenter = LatLng(
                      centers.map((c) => c.latitude).reduce((a, b) => a + b) /
                          centers.length,
                      centers.map((c) => c.longitude).reduce((a, b) => a + b) /
                          centers.length,
                    );
                    final maxLatDelta = allPoints
                        .map((p) => (p.latitude - avgCenter.latitude).abs())
                        .reduce((a, b) => a > b ? a : b);
                    final maxLngDelta = allPoints
                        .map((p) => (p.longitude - avgCenter.longitude).abs())
                        .reduce((a, b) => a > b ? a : b);
                    // Floor the deltas so a tiny route cannot produce a
                    // degenerate (zero-area) bounds and a broken zoom.
                    final latDelta = maxLatDelta < 0.002 ? 0.002 : maxLatDelta;
                    final lngDelta = maxLngDelta < 0.002 ? 0.002 : maxLngDelta;

                    _hasFittedMap = true;
                    _scheduleFit(
                      LatLngBounds.fromPoints([
                        LatLng(
                          avgCenter.latitude - latDelta,
                          avgCenter.longitude - lngDelta,
                        ),
                        LatLng(
                          avgCenter.latitude + latDelta,
                          avgCenter.longitude + lngDelta,
                        ),
                      ]),
                    );
                  }

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: MapWidget(
                          mapController: _mapController,
                          currentLocation: null,
                          onMapReady: _onMapReady,
                          initialCameraFit: _pendingFitBounds == null
                              ? null
                              : CameraFit.bounds(
                                  bounds: _pendingFitBounds!,
                                  padding: const EdgeInsets.all(40),
                                  maxZoom: 17,
                                ),
                          pathSegments: pathSegments,
                          customMarkers: markers,
                          interactiveFlags:
                              InteractiveFlag.pinchZoom |
                              InteractiveFlag.drag |
                              InteractiveFlag.doubleTapZoom,
                        ),
                      ),
                      if (widget.onBack != null)
                        Positioned(
                          top: MediaQuery.of(context).padding.top + 16,
                          left: 16,
                          child: Material(
                            elevation: 4,
                            borderRadius: BorderRadius.circular(8),
                            color: Theme.of(context).colorScheme.surface,
                            child: IconButton(
                              icon: Icon(
                                Icons.arrow_back,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              tooltip: S.tr('backToHome'),
                              onPressed: widget.onBack,
                            ),
                          ),
                        ),
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 16,
                        right: 16,
                        child: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(8),
                          color: Theme.of(context).colorScheme.surface,
                          child: IconButton(
                            icon: Badge(
                              isLabelVisible:
                                  filter != _JourneyFilter.day ||
                                  period.isNotEmpty,
                              smallSize: 8,
                              child: Icon(
                                Icons.tune,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            tooltip: S.tr('filters'),
                            onPressed: () =>
                                _showFilterSheet(context, filter, period),
                          ),
                        ),
                      ),
                      if (filtered.isNotEmpty)
                        Positioned(
                          bottom: MediaQuery.of(context).padding.bottom + 16,
                          left: 16,
                          right: 72,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _buildTotalPills(filtered, scheme),
                          ),
                        ),
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Column(
                          children: [
                            FloatingActionButton(
                              heroTag: null,
                              mini: true,
                              tooltip: S.tr('focusRoutes'),
                              onPressed: () => _focusOnRoutes(filtered),
                              child: const Icon(Icons.center_focus_strong),
                            ),
                            const SizedBox(height: 8),
                            FloatingActionButton(
                              heroTag: null,
                              mini: true,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AllJourneysListPage(),
                                  ),
                                ).then((_) => _reload());
                              },
                              child: const Icon(Icons.menu),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  int _fitAttempts = 0;
  LatLngBounds? _pendingFitBounds;

  void _scheduleFit(LatLngBounds bounds) {
    _pendingFitBounds = bounds;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final b = _pendingFitBounds;
      if (b == null) return;
      _pendingFitBounds = null;
      _fitMapBounds(b);
    });
  }

  void _onMapReady() {
    final b = _pendingFitBounds;
    if (b == null) return;
    _pendingFitBounds = null;
    _fitMapBounds(b);
  }

  void _fitMapBounds(LatLngBounds bounds) {
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(40),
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

  void _focusOnRoutes(List<Map<String, dynamic>> journeys) {
    final points = <LatLng>[
      ...journeys.expand((j) => _decodePoints(j['pathPoints'])),
      ...journeys.expand((j) => _decodePoints(j['rawPath'])),
    ];
    if (points.isEmpty) return;
    var bounds = LatLngBounds.fromPoints(points);
    final sw = bounds.southWest;
    final ne = bounds.northEast;
    if (ne.latitude - sw.latitude < 0.001 &&
        ne.longitude - sw.longitude < 0.001) {
      bounds = LatLngBounds.fromPoints([
        LatLng(sw.latitude - 0.001, sw.longitude - 0.001),
        LatLng(ne.latitude + 0.001, ne.longitude + 0.001),
      ]);
    }
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(40),
          maxZoom: 17,
        ),
      );
    } catch (_) {}
  }

  LatLng? _centerOf(List<Map<String, dynamic>> journeys) {
    final points = <LatLng>[
      ...journeys.expand((j) => _decodePoints(j['pathPoints'])),
      ...journeys.expand((j) => _decodePoints(j['rawPath'])),
    ];
    if (points.isEmpty) return null;
    final bounds = LatLngBounds.fromPoints(points);
    return LatLng(
      (bounds.southWest.latitude + bounds.northEast.latitude) / 2,
      (bounds.southWest.longitude + bounds.northEast.longitude) / 2,
    );
  }

  void _showFilterSheet(
    BuildContext context,
    _JourneyFilter filter,
    Set<_PeriodFilter> periods,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.tr('filters'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      S.tr('period'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final f in _JourneyFilter.values)
                          _FilterChip(
                            label: S.tr(
                              f == _JourneyFilter.day
                                  ? 'filterDay'
                                  : f == _JourneyFilter.week
                                  ? 'filterWeek'
                                  : 'filterMonth',
                            ),
                            selected: filter == f,
                            onSelected: (_) {
                              _filterNotifier.value = f;
                              setSheetState(() => filter = f);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      S.tr('timeOfDay'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final p in _PeriodFilter.values)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          S.tr(
                            p == _PeriodFilter.morning
                                ? 'filterMorning'
                                : 'filterEvening',
                          ),
                        ),
                        value: periods.contains(p),
                        onChanged: (checked) {
                          final next = Set<_PeriodFilter>.of(periods);
                          if (checked == true) {
                            next.add(p);
                          } else {
                            next.remove(p);
                          }
                          _periodNotifier.value = next;
                          setSheetState(() => periods = next);
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _filterByPeriod(
    List<Map<String, dynamic>> journeys,
    Set<_PeriodFilter> periods,
  ) {
    if (periods.isEmpty) return journeys;
    return journeys.where((j) {
      final iso = j['timestamp'] as String? ?? '';
      if (iso.isEmpty) return false;
      final dt = DateTime.tryParse(iso)?.toLocal();
      if (dt == null) return false;
      return periods.any((p) {
        switch (p) {
          case _PeriodFilter.morning:
            return dt.hour >= 5 && dt.hour < 12;
          case _PeriodFilter.evening:
            return dt.hour >= 17 && dt.hour < 22;
        }
      });
    }).toList();
  }

  double _journeyDistance(Map<String, dynamic> journey) {
    final stored = (journey['distanceMeters'] as num?)?.toDouble() ?? 0;
    if (stored > 0) return stored;
    return PathMetrics.totalDistance(_decodePoints(journey['pathPoints']));
  }

  List<Widget> _buildTotalPills(
    List<Map<String, dynamic>> journeys,
    ColorScheme scheme,
  ) {
    final totalSeconds = journeys.fold<int>(
      0,
      (sum, j) => sum + ((j['durationSeconds'] as num?)?.toInt() ?? 0),
    );
    final totalMeters = journeys.fold<double>(
      0,
      (sum, j) => sum + _journeyDistance(j),
    );
    final speedKmh = totalSeconds > 0
        ? (totalMeters / totalSeconds) * 3.6
        : 0.0;

    return [
      _buildInfoPill(scheme, Icons.straighten, S.formatDistance(totalMeters)),
      _buildInfoPill(
        scheme,
        Icons.timer,
        _formatDuration(Duration(seconds: totalSeconds)),
      ),
      _buildInfoPill(
        scheme,
        Icons.speed,
        '${speedKmh.toStringAsFixed(1)} km/h',
      ),
    ];
  }

  Widget _buildInfoPill(ColorScheme scheme, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surface.withAlpha(0xE6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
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

  List<Map<String, dynamic>> _filterJourneys(
    List<Map<String, dynamic>> journeys,
    _JourneyFilter filter,
  ) {
    final now = DateTime.now();
    return journeys.where((j) {
      final iso = j['timestamp'] as String? ?? '';
      if (iso.isEmpty) return false;
      final dt = DateTime.tryParse(iso)?.toLocal();
      if (dt == null) return false;
      switch (filter) {
        case _JourneyFilter.day:
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        case _JourneyFilter.week:
          return now.difference(dt).inDays < 7;
        case _JourneyFilter.month:
          return dt.year == now.year && dt.month == now.month;
      }
    }).toList();
  }

  Color _shadeForIndex(int index, int total, Color primary) {
    final base = HSLColor.fromColor(primary);
    final lightness = 0.25 + (index / (total > 0 ? total : 1)) * 0.55;
    return base.withLightness(lightness.clamp(0.0, 1.0)).toColor();
  }

  List<PathSegment> _buildPathSegments(
    List<Map<String, dynamic>> journeys,
    ColorScheme scheme,
  ) {
    return journeys.asMap().entries.map((e) {
      final color = _shadeForIndex(e.key, journeys.length, scheme.primary);
      final points = _decodePoints(e.value['pathPoints']);
      return PathSegment(
        points: points.isNotEmpty ? points : _decodePoints(e.value['rawPath']),
        color: color,
      );
    }).toList();
  }

  List<Marker> _combinedMarkers(List<Map<String, dynamic>> journeys) {
    return journeys.expand((j) => _decodeMarkers(j['markers'])).map((m) {
      return Marker(
        point: m.point,
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(m.label)));
          },
          child: const Icon(Icons.location_on, color: Colors.orange, size: 32),
        ),
      );
    }).toList();
  }

  List<LatLng> _decodePoints(dynamic data) {
    final points = data as List<dynamic>? ?? [];
    return points.map((p) {
      final point = p as Map<String, dynamic>;
      return LatLng(
        (point['lat'] as num).toDouble(),
        (point['lng'] as num).toDouble(),
      );
    }).toList();
  }

  List<MarkerData> _decodeMarkers(dynamic data) {
    final markers = data as List<dynamic>? ?? [];
    return markers.map((m) {
      final marker = m as Map<String, dynamic>;
      return MarkerData(
        point: LatLng(
          (marker['lat'] as num).toDouble(),
          (marker['lng'] as num).toDouble(),
        ),
        label: marker['label'] as String? ?? '',
      );
    }).toList();
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
    );
  }
}
