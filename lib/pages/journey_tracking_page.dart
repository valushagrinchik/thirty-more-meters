import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'dart:async';
import 'package:thirty_more_meters/services/auth_service.dart';
// import 'package:thirty_more_meters/services/achievement_service.dart';
import 'package:thirty_more_meters/services/location_service.dart';
import 'package:thirty_more_meters/services/routing_service.dart';
import 'package:thirty_more_meters/services/building_service.dart';
import 'package:thirty_more_meters/services/road_snap_service.dart';
import 'package:thirty_more_meters/services/save_service.dart';
import 'package:thirty_more_meters/services/draft_service.dart';
import 'package:thirty_more_meters/services/home_service.dart';
import 'package:thirty_more_meters/services/log_service.dart';
import 'package:thirty_more_meters/services/osm_cache_service.dart';
import 'package:thirty_more_meters/utils/path_simplifier.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';
import 'package:thirty_more_meters/widgets/bottom_panel_widget.dart';
import 'package:thirty_more_meters/widgets/center_location_button.dart';
import 'package:thirty_more_meters/widgets/journeys_link.dart';
import 'package:thirty_more_meters/widgets/logs_button.dart';
// import 'package:thirty_more_meters/widgets/marker_name_dialog.dart';
import 'package:thirty_more_meters/widgets/permission_plate.dart';
import 'package:thirty_more_meters/pages/journeys_list_page.dart';
import 'package:thirty_more_meters/pages/edit_journey_page.dart';

class JourneyTrackingPage extends StatefulWidget {
  const JourneyTrackingPage({super.key});

  @override
  State<JourneyTrackingPage> createState() => _JourneyTrackingPageState();
}

class _JourneyTrackingPageState extends State<JourneyTrackingPage> {
  final MapController mapController = MapController();
  List<LatLng> _pathPoints = [];
  List<LatLng> _rawPathPoints = [];
  List<List<LatLng>> _previousPaths = [];
  bool _isTracking = false;
  LatLng? _currentLocation;
  StreamSubscription<LocationData>? _locationSubscription;
  bool _hasPermission = false;
  DateTime? _trackingStartTime;
  Duration _trackingDuration = Duration.zero;
  final ValueNotifier<Duration> _trackingDurationNotifier = ValueNotifier(
    Duration.zero,
  );
  Timer? _durationTimer;
  Timer? _draftTimer;
  Timer? _simulationTimer;
  List<MarkerData> _customMarkerData = [];
  List<BuildingPolygon> _buildings = [];

  List<RoadSegment> _roads = [];

  bool _snapToRoads = true;
  bool _isPaused = false;
  bool _isPreloading = false;
  HomePoint? _homePoint;

  // Radius used to preload buildings and roads at the start of a journey,
  // covering the whole typical walk in one request.
  static const double _preloadRadiusMeters = 1000.0;

  // Areas already covered by building/road fetches in this session.
  // Used to avoid redundant network requests when the route returns
  // to a previously loaded area.
  final List<({LatLng center, double radiusMeters})> _buildingCoverage = [];
  final List<({LatLng center, double radiusMeters})> _roadCoverage = [];

  // Synthetic test building created by the simulator, so it can be
  // removed when a real journey starts.
  BuildingPolygon? _syntheticBuilding;
  LatLng? _syntheticCenter;

  final LocationService _locationService = LocationService();
  final RoutingService _routingService = RoutingService();
  // final AchievementService _achievementService = AchievementService();

  AuthService get _authService => AuthService();

  @override
  void initState() {
    super.initState();
    _loadHomePoint();
    _checkPermission();
  }

  Future<void> _loadHomePoint() async {
    _homePoint = await HomeService.load();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _durationTimer?.cancel();
    _trackingDurationNotifier.dispose();
    _locationService.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final granted = await _locationService.requestLocationPermission();
    setState(() {
      _hasPermission = granted;
    });

    // Get current location when permission is granted
    if (_hasPermission) {
      await _getCurrentLocationAndCenter();
      await _checkForDraft();
    }
  }

  Future<void> _getCurrentLocationAndCenter({bool center = true}) async {
    try {
      // Check if location service is enabled
      bool serviceEnabled = await _locationService.checkServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      final locationData = await _locationService.getLocation();
      if (locationData != null &&
          locationData.latitude != null &&
          locationData.longitude != null) {
        final currentLocation = LatLng(
          locationData.latitude!,
          locationData.longitude!,
        );
        setState(() {
          _currentLocation = currentLocation;
        });
        // Center map on current location
        if (center) {
          mapController.move(currentLocation, 15.0);
        }
      }
    } catch (e) {
      // Handle location errors silently
    }
  }

  void _centerOnCurrentLocation() {
    unawaited(_getCurrentLocationAndCenter());
  }

  Future<void> _setHomePoint() async {
    if (_homePoint != null) {
      final action = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Home point'),
          content: const Text(
            'Home point is already set. What would you like to do?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('clear'),
              child: const Text('Clear'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('update'),
              child: const Text('Update to current'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (action == 'clear') {
        await HomeService.clear();
        _homePoint = null;
        if (mounted) setState(() {});
        _showTopSnackBar('Home point cleared');
        return;
      }
      if (action != 'update') return;
    }

    await _getCurrentLocationAndCenter(center: false);
    if (_currentLocation == null) {
      _showTopSnackBar('Could not get current location');
      return;
    }

    await HomeService.save(_currentLocation!, radiusMeters: 500.0);
    _homePoint = HomePoint(point: _currentLocation!, radiusMeters: 500.0);
    if (mounted) setState(() {});
    _showTopSnackBar('Home point set');
  }

  Future<void> _startTracking({bool continueRoute = false}) async {
    LogService.log('startTracking continueRoute=$continueRoute');
    if (!_hasPermission) {
      await _checkPermission();
      if (!_hasPermission) return;
    }

    // Configure location settings for background tracking
    bool serviceEnabled = await _locationService.checkServiceEnabled();
    if (!serviceEnabled) return;

    PermissionStatus permission = await _locationService.checkPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _locationService.requestPermission();
      if (permission != PermissionStatus.granted) return;
    }

    // Pre-load building and road data for the start location.
    await _preloadStartData(continueRoute: continueRoute);

    // Enable background mode and reduce update frequency to lower the load
    // on the UI thread.
    _locationService.enableBackgroundMode(enable: true);
    await _locationService.configureForTracking();

    setState(() {
      _isTracking = true;
      _isPaused = false;
      if (!continueRoute) {
        _pathPoints.clear();
        _rawPathPoints.clear();
        _previousPaths.clear();
        _trackingStartTime = DateTime.now();
        _trackingDuration = Duration.zero;
        _trackingDurationNotifier.value = _trackingDuration;
      } else {
        _trackingStartTime = DateTime.now().subtract(_trackingDuration);
      }
    });

    // Add achievement for starting tracking
    // if (!continueRoute) {
    //   _achievementService.resetAchievements();
    //   _achievementService.achievements.add('first_steps');
    //   setState(() {});
    // }

    // Start duration timer. Updates a ValueNotifier instead of calling
    // setState so the whole map page isn't rebuilt every second.
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _trackingStartTime != null) {
        _trackingDuration = DateTime.now().difference(_trackingStartTime!);
        _trackingDurationNotifier.value = _trackingDuration;
      }
    });

    // Save the current progress to disk every 30 seconds so the route is not
    // lost if the app is killed by the OS.
    _draftTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) _saveDraft();
    });

    // Adjust the starting point away from any building before tracking begins.
    if (_currentLocation != null) {
      final adjusted = BuildingService.adjustPoint(
        _currentLocation!,
        _buildings,
      );
      if (adjusted != _currentLocation) {
        _currentLocation = adjusted;
        if (mounted) setState(() {});
      }
      if (!continueRoute) {
        mapController.move(_currentLocation!, 15.0);
      }
    }

    _locationSubscription = _locationService.locationStream?.listen((
      LocationData locationData,
    ) async {
      if (!mounted || !_isTracking) return;

      if (locationData.latitude != null && locationData.longitude != null) {
        await _processPoint(
          LatLng(locationData.latitude!, locationData.longitude!),
        );
      }
    });
  }

  Future<void> _processPoint(LatLng rawPoint) async {
    // Keep the unadjusted raw point for debugging (drawn in grey on the map).
    _rawPathPoints.add(rawPoint);

    // Ensure building data is loaded for the first point.
    if (_buildings.isEmpty) {
      await _fetchBuildingsIfNeeded(rawPoint);
    } else {
      unawaited(_fetchBuildingsIfNeeded(rawPoint));
    }

    // Ensure road data is loaded if the user wants to snap to footways.
    if (_snapToRoads && _roads.isEmpty) {
      await _fetchRoadsIfNeeded(rawPoint);
    } else if (_snapToRoads) {
      unawaited(_fetchRoadsIfNeeded(rawPoint));
    }

    // If the raw GPS point is inside a building, move it outside to keep
    // the walking path on the street/sidewalk/park.
    var newPoint = BuildingService.adjustPoint(rawPoint, _buildings);

    // Optionally snap the point to the nearest pedestrian way.
    if (_snapToRoads && _roads.isNotEmpty) {
      final snapped = RoadSnapService.snapPoint(newPoint, _roads);
      if (snapped != null) newPoint = snapped;
    }

    // Update marker position even when the point isn't added to the path.
    if (mounted) {
      setState(() {
        _currentLocation = newPoint;
      });
    }

    // Only add the point to the path when it's at least ~5m from the
    // previous one. This keeps the polyline small and cheap to rebuild.
    final lastPathPoint = _pathPoints.isNotEmpty ? _pathPoints.last : null;
    if (lastPathPoint == null ||
        const Distance().distance(lastPathPoint, newPoint) >= 5.0) {
      // Use the building-adjusted point so the path stays outside buildings.
      List<LatLng> routePoints = [newPoint];
      if (_pathPoints.isNotEmpty) {
        routePoints = await _routingService.getRoutePoints(
          _pathPoints.last,
          newPoint,
        );
      }

      if (mounted) {
        setState(() {
          _pathPoints.addAll(routePoints);
          // Periodically run the existing Ramer-Douglas-Peucker simplifier
          // so the blue path stays light and straight segments don't overgrow.
          if (_pathPoints.length >= 20 && _pathPoints.length % 20 == 0) {
            _pathPoints = PathSimplifier.simplify(_pathPoints, epsilon: 5.0);
          }
        });
      }
    }

    // All achievement checks happen inside AchievementService:
    // significant-movement tracking, patient_walker, and loop_master
    // (the heavy loop scan runs on a separate isolate via compute).
    // final newAchievements = await _achievementService.checkAchievementsAsync(
    //   newPoint,
    //   _pathPoints,
    // );
    // if (mounted && newAchievements.isNotEmpty) {
    //   setState(() {});
    // }
    // if (mounted && _isTracking && newAchievements.contains('patient_walker')) {
    //   Future.delayed(const Duration(milliseconds: 500), () {
    //     if (mounted && _isTracking) {
    //       showMarkerNameDialog(
    //         context,
    //         currentLocation: _currentLocation,
    //         onAddMarker: _addMarker,
    //       );
    //     }
    //   });
    // }
  }

  Future<void> _stopTracking() async {
    LogService.log('stopTracking');
    await _saveDraft();
    _durationTimer?.cancel();
    _draftTimer?.cancel();
    _simulationTimer?.cancel();
    await _locationSubscription?.cancel();

    setState(() {
      _isTracking = false;
      _isPaused = false;
      _trackingStartTime = null;
    });
    // _achievementService.resetTracking();
  }

  Future<void> _startNewTracking() async {
    setState(() {
      _isPaused = false;
      _pathPoints.clear();
      _rawPathPoints.clear();
      _previousPaths.clear();
      _roads.clear();
      _trackingDuration = Duration.zero;
      _trackingStartTime = null;
      _currentLocation = null;
      _customMarkerData.clear();
    });
    await _startTracking(continueRoute: false);
  }

  Future<void> _pauseTracking() async {
    await _stopTracking();
    setState(() {
      _isPaused = true;
    });
  }

  Future<void> _resumeTracking() async {
    await _startTracking(continueRoute: true);
  }

  Future<void> _onStopPressed() async {
    await _stopTracking();
  }

  Future<void> _onSavePressed() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditJourneyPage(
          pathPoints: _pathPoints,
          rawPath: _rawPathPoints,
          markers: _customMarkerData,
          achievements: const <String>[],
          duration: _trackingDuration,
        ),
      ),
    );

    if (saved == true && mounted) {
      _trackingDuration = Duration.zero;
      _trackingDurationNotifier.value = _trackingDuration;
      _trackingStartTime = null;
      // _achievementService.resetAchievements();
      _pathPoints.clear();
      _rawPathPoints.clear();
      _previousPaths.clear();
      _roads.clear();
      _customMarkerData.clear();
      setState(() {});
      _showTopSnackBar('Journey saved');
    }
  }

  Future<void> _onResetPressed() async {
    await _stopTracking();
    await DraftService.clear();
    // _achievementService.resetAchievements();
    setState(() {
      _pathPoints.clear();
      _rawPathPoints.clear();
      _roads.clear();
      _trackingDuration = Duration.zero;
      _trackingDurationNotifier.value = _trackingDuration;
      _customMarkerData.clear();
    });
  }

  Future<void> _saveDraft() async {
    if (!_isTracking) return;
    await DraftService.save(
      pathPoints: _pathPoints,
      rawPathPoints: _rawPathPoints,
      markers: _customMarkerData,
      duration: _trackingDuration,
      snapToRoads: _snapToRoads,
    );
  }

  Future<void> _checkForDraft() async {
    final draft = await DraftService.load();
    if (draft == null || !mounted) return;

    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unsaved Journey'),
        content: Text(
          'You have an unfinished journey of '
          '${draft.duration.inMinutes} min. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (shouldContinue == true) {
      _continueDraft(draft);
    } else {
      await DraftService.clear();
    }
  }

  void _continueDraft(DraftJourney draft) {
    setState(() {
      _pathPoints = List.of(draft.pathPoints);
      _rawPathPoints = List.of(draft.rawPathPoints);
      _customMarkerData = List.of(draft.markers);
      _trackingDuration = draft.duration;
      _trackingDurationNotifier.value = _trackingDuration;
      _snapToRoads = draft.snapToRoads;
    });
    _startTracking(continueRoute: true);
  }

  Future<void> _simulateTracking() async {
    LogService.log('simulateTracking');
    if (_isTracking || _currentLocation == null) return;

    _locationService.enableBackgroundMode(enable: false);
    setState(() {
      _isTracking = true;
      _isPaused = false;
      _pathPoints.clear();
      _rawPathPoints.clear();
      _previousPaths.clear();
      _trackingStartTime = DateTime.now();
      _trackingDuration = Duration.zero;
      _trackingDurationNotifier.value = _trackingDuration;
    });
    // _achievementService.resetAchievements();
    // _achievementService.achievements.add('first_steps');
    setState(() {});

    // Re-use already loaded data if it covers the current location;
    // otherwise fetch for the simulation area.
    await _fetchBuildingsIfNeeded(_currentLocation!);
    if (_snapToRoads) {
      await _fetchRoadsIfNeeded(_currentLocation!, radiusMeters: 150.0);
    }

    final LatLng center;
    if (_buildings.isNotEmpty) {
      center = _buildings.first.centroid;
    } else {
      // No real buildings from Overpass — create a synthetic one for testing.
      center = _currentLocation!;
      final synthetic = _createSyntheticBuilding(center);
      setState(() {
        _buildings = [synthetic];
      });
      _syntheticBuilding = synthetic;
      _syntheticCenter = center;
      _buildingCoverage.add((center: center, radiusMeters: 100.0));
      _showTopSnackBar(
        'No real buildings found, using a synthetic test building',
        duration: const Duration(seconds: 4),
      );
    }

    final points = _generateSimulationPoints(center);
    if (points.isEmpty) return;

    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _trackingStartTime != null) {
        _trackingDuration = DateTime.now().difference(_trackingStartTime!);
        _trackingDurationNotifier.value = _trackingDuration;
      }
    });

    _draftTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) _saveDraft();
    });

    var index = 0;
    _simulationTimer = Timer.periodic(const Duration(seconds: 1), (
      timer,
    ) async {
      if (!mounted || !_isTracking) {
        timer.cancel();
        return;
      }
      if (index >= points.length) {
        timer.cancel();
        return;
      }
      await _processPoint(points[index]);
      index++;
    });
  }

  List<LatLng> _generateSimulationPoints(LatLng center) {
    const halfSide = 40.0;
    const pointsPerSide = 15;
    const distance = Distance();
    final points = <LatLng>[];

    // Distance from the square center to any corner.
    final cornerDistance = halfSide * 1.41421356;
    const cornerBearings = [225.0, 315.0, 45.0, 135.0];
    final corners = <LatLng>[
      for (final bearing in cornerBearings)
        distance.offset(center, cornerDistance, bearing),
    ];

    for (int side = 0; side < 4; side++) {
      final start = corners[side];
      final end = corners[(side + 1) % 4];
      final bearing = side == 0
          ? 0.0
          : side == 1
          ? 90.0
          : side == 2
          ? 180.0
          : 270.0;
      final sideLength = distance.distance(start, end);

      for (int i = 0; i <= pointsPerSide; i++) {
        // Skip the start of all sides except the first to avoid duplicates.
        if (side > 0 && i == 0) continue;
        final along = sideLength * i / pointsPerSide;
        var point = distance.offset(start, along, bearing);
        // Small GPS-like jitter.
        point = distance.offset(
          point,
          i.isEven ? 0.8 : -0.6,
          (bearing + 45) % 360,
        );
        points.add(point);
      }
    }

    return points;
  }

  BuildingPolygon _createSyntheticBuilding(LatLng center) {
    const halfSide = 50.0;
    const distance = Distance();
    const cornersBearings = [315.0, 45.0, 135.0, 225.0];
    final points = <LatLng>[
      for (final bearing in cornersBearings)
        distance.offset(center, halfSide * 1.41421356, bearing),
      distance.offset(center, halfSide * 1.41421356, cornersBearings.first),
    ];
    return BuildingPolygon(
      points: points,
      centroid: center,
      bounds: BuildingBounds.fromPoints(points),
    );
  }

  Future<void> _preloadStartData({bool continueRoute = false}) async {
    LogService.log('preload start continueRoute=$continueRoute');
    LatLng? preloadCenter;
    if (continueRoute && _pathPoints.isNotEmpty) {
      preloadCenter = _pathPoints.last;
    } else if (!continueRoute) {
      await _getCurrentLocationAndCenter(center: false);
      preloadCenter = _currentLocation;
    }

    if (preloadCenter == null) return;

    // Remove any synthetic test building from a previous simulation so a
    // real journey starts with only real OSM data.
    if (_syntheticBuilding != null) {
      _buildings = _buildings
          .where((b) => !identical(b, _syntheticBuilding))
          .toList();
      if (_syntheticCenter != null) {
        _buildingCoverage.removeWhere((c) => c.center == _syntheticCenter);
      }
      _syntheticBuilding = null;
      _syntheticCenter = null;
    }

    // If the start location is inside the home radius, use the home point as
    // the preload center so all familiar buildings are available immediately.
    if (_homePoint != null) {
      final distance = const Distance().distance(
        _homePoint!.point,
        preloadCenter,
      );
      if (distance <= _homePoint!.radiusMeters) {
        preloadCenter = _homePoint!.point;
      }
    }

    final bool useHomeRadius =
        _homePoint != null && preloadCenter == _homePoint!.point;
    final buildingRadius = useHomeRadius
        ? _homePoint!.radiusMeters
        : _preloadRadiusMeters;
    final roadRadius = useHomeRadius
        ? _homePoint!.radiusMeters
        : _preloadRadiusMeters;

    setState(() {
      _isPreloading = true;
    });
    await _fetchBuildingsIfNeeded(preloadCenter, radiusMeters: buildingRadius);
    if (_snapToRoads) {
      await _fetchRoadsIfNeeded(preloadCenter, radiusMeters: roadRadius);
    }
    if (mounted) {
      setState(() {
        _isPreloading = false;
      });
    }
  }

  Future<void> _fetchBuildingsIfNeeded(
    LatLng location, {
    double radiusMeters = 200.0,
  }) async {
    // Skip the network call if this point is inside a previously
    // fetched coverage area.
    for (final coverage in _buildingCoverage) {
      final distance = const Distance().distance(coverage.center, location);
      if (distance <= coverage.radiusMeters) {
        LogService.log('buildings coverage hit');
        return;
      }
    }

    _buildingCoverage.add((center: location, radiusMeters: radiusMeters));

    // Try the shared-prefs cache before hitting the network.
    final cached = await OsmCacheService.loadBuildings(location);
    if (cached != null && cached.isNotEmpty) {
      _buildings = _mergeBuildings(_buildings, cached);
      LogService.log('buildings cache hit ${cached.length}');
      if (mounted) setState(() {});
      return;
    }

    LogService.log('buildings network fetch');
    final buildings = await BuildingService.fetchBuildings(
      location,
      radiusMeters: radiusMeters,
    );

    if (mounted) {
      _buildings = _mergeBuildings(_buildings, buildings);
      if (buildings.isNotEmpty) {
        unawaited(
          OsmCacheService.saveBuildings(
            location,
            _buildings,
            radiusMeters: radiusMeters,
          ),
        );
      }
      setState(() {});
    }
  }

  Future<void> _fetchRoadsIfNeeded(
    LatLng location, {
    double radiusMeters = 50.0,
  }) async {
    for (final coverage in _roadCoverage) {
      final distance = const Distance().distance(coverage.center, location);
      if (distance <= coverage.radiusMeters) {
        LogService.log('roads coverage hit');
        return;
      }
    }

    _roadCoverage.add((center: location, radiusMeters: radiusMeters));

    final cached = await OsmCacheService.loadRoads(location);
    if (cached != null && cached.isNotEmpty) {
      _roads = _mergeRoads(_roads, cached);
      LogService.log('roads cache hit ${cached.length}');
      if (mounted) setState(() {});
      return;
    }

    LogService.log('roads network fetch');
    final roads = await RoadSnapService.fetchNearbyWays(
      location,
      radiusMeters: radiusMeters,
    );

    if (mounted) {
      _roads = _mergeRoads(_roads, roads);
      if (roads.isNotEmpty) {
        unawaited(
          OsmCacheService.saveRoads(
            location,
            _roads,
            radiusMeters: radiusMeters,
          ),
        );
      }
      setState(() {});
    }
  }

  List<BuildingPolygon> _mergeBuildings(
    List<BuildingPolygon> existing,
    List<BuildingPolygon> fetched,
  ) {
    final merged = <String, BuildingPolygon>{};

    for (final building in existing) {
      final key = _polygonKey(building);
      merged[key] = building;
    }
    for (final building in fetched) {
      final key = _polygonKey(building);
      merged[key] = building;
    }

    return merged.values.toList();
  }

  List<RoadSegment> _mergeRoads(
    List<RoadSegment> existing,
    List<RoadSegment> fetched,
  ) {
    final merged = <String, RoadSegment>{};

    for (final road in existing) {
      final key = _roadKey(road);
      merged[key] = road;
    }
    for (final road in fetched) {
      final key = _roadKey(road);
      merged[key] = road;
    }

    return merged.values.toList();
  }

  String _polygonKey(BuildingPolygon building) {
    return building.points
        .map(
          (p) =>
              '${p.latitude.toStringAsFixed(7)},${p.longitude.toStringAsFixed(7)}',
        )
        .join('|');
  }

  String _roadKey(RoadSegment road) {
    final points = road.points
        .map(
          (p) =>
              '${p.latitude.toStringAsFixed(7)},${p.longitude.toStringAsFixed(7)}',
        )
        .join('|');
    return '$points|${road.type ?? ''}';
  }

  // void _addMarker(LatLng position, String label) {
  //   setState(() {
  //     _customMarkerData.add(MarkerData(point: position, label: label));
  //   });
  // }

  void _showTopSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    final screenHeight = MediaQuery.of(context).size.height;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: screenHeight - statusBarHeight - 100,
          left: 16,
          right: 16,
        ),
        duration: duration,
      ),
    );
  }

  List<Marker> _buildMarkers() {
    return _customMarkerData.map((data) {
      final label = data.label;
      return Marker(
        point: data.point,
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () {
            // Show marker info when tapped
            _showTopSnackBar(label);
          },
          child: const Icon(Icons.location_on, color: Colors.orange, size: 32),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: !_hasPermission
          ? PermissionPlate(onPressed: _checkPermission)
          : Stack(
              children: [
                // Map occupies the top 65% of the screen.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  bottom:
                      BottomPanelWidget.panelHeight -
                      BottomPanelWidget.cornerRadius,
                  child: MapWidget(
                    mapController: mapController,
                    currentLocation: _currentLocation,
                    pathPoints: _pathPoints,
                    rawPath: _rawPathPoints,
                    customMarkers: _buildMarkers(),
                    buildings: _buildings,
                  ),
                ),
                // Bottom panel — positioned inside the widget itself.
                BottomPanelWidget(
                  isTracking: _isTracking,
                  isPaused: _isPaused,
                  trackingDurationNotifier: _trackingDurationNotifier,
                  onStart: _startNewTracking,
                  onPause: _pauseTracking,
                  onContinue: _resumeTracking,
                  onStop: _onStopPressed,
                  onSave: _onSavePressed,
                  onReset: _onResetPressed,
                  canSave: !_isTracking && !_isPaused && _pathPoints.isNotEmpty,
                  userName:
                      _authService.currentUser?.displayName ??
                      _authService.currentUser?.email ??
                      'User',
                  snapToRoads: _snapToRoads,
                  onSnapToRoadsChanged: (value) {
                    setState(() {
                      _snapToRoads = value;
                      if (!value) _roads.clear();
                    });
                  },
                ),
                // Link to saved journeys
                JourneysLink(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const JourneysListPage(),
                      ),
                    );
                  },
                ),
                // Center on current location button
                CenterLocationButton(onPressed: _centerOnCurrentLocation),
                // Open the on-device log viewer
                const LogsButton(),
                if (!_isTracking)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 16,
                    child: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white,
                      child: IconButton(
                        icon: const Icon(Icons.bug_report, color: Colors.blue),
                        tooltip: 'Simulate route',
                        onPressed: _simulateTracking,
                      ),
                    ),
                  ),
                if (!_isTracking)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 72,
                    child: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white,
                      child: IconButton(
                        icon: Icon(
                          _homePoint == null ? Icons.home_outlined : Icons.home,
                          color: _homePoint == null ? Colors.grey : Colors.blue,
                        ),
                        tooltip: 'Set home point',
                        onPressed: _setHomePoint,
                      ),
                    ),
                  ),
                if (_isPreloading)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text(
                              'Loading buildings...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
