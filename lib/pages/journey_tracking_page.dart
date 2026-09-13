import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'dart:async';
import 'package:thirty_more_meters/services/auth_service.dart';
import 'package:thirty_more_meters/services/achievement_service.dart';
import 'package:thirty_more_meters/services/location_service.dart';
import 'package:thirty_more_meters/services/routing_service.dart';
import 'package:thirty_more_meters/services/building_service.dart';
import 'package:thirty_more_meters/services/road_snap_service.dart';
import 'package:thirty_more_meters/services/save_service.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';
import 'package:thirty_more_meters/widgets/bottom_panel_widget.dart';
import 'package:thirty_more_meters/widgets/center_location_button.dart';
import 'package:thirty_more_meters/widgets/journeys_link.dart';
import 'package:thirty_more_meters/widgets/marker_name_dialog.dart';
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
  List<MarkerData> _customMarkerData = [];
  List<BuildingPolygon> _buildings = [];
  LatLng? _lastBuildingFetchLocation;
  List<RoadSegment> _roads = [];
  LatLng? _lastRoadFetchLocation;
  bool _snapToRoads = true;
  bool _isPaused = false;

  final LocationService _locationService = LocationService();
  final RoutingService _routingService = RoutingService();
  final AchievementService _achievementService = AchievementService();

  AuthService get _authService => AuthService();

  @override
  void initState() {
    super.initState();
    _checkPermission();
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
      _getCurrentLocationAndCenter();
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

  Future<void> _startTracking({bool continueRoute = false}) async {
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
        _roads.clear();
        _lastRoadFetchLocation = null;
        _trackingStartTime = DateTime.now();
        _trackingDuration = Duration.zero;
        _trackingDurationNotifier.value = _trackingDuration;
      } else {
        _trackingStartTime = DateTime.now().subtract(_trackingDuration);
      }
    });

    // Add achievement for starting tracking
    if (!continueRoute) {
      _achievementService.resetAchievements();
      _achievementService.achievements.add('first_steps');
      setState(() {});
    }

    // Start duration timer. Updates a ValueNotifier instead of calling
    // setState so the whole map page isn't rebuilt every second.
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _trackingStartTime != null) {
        _trackingDuration = DateTime.now().difference(_trackingStartTime!);
        _trackingDurationNotifier.value = _trackingDuration;
      }
    });

    // Get current location immediately when starting a new route and center the map.
    // When continuing we keep the current viewport so the user's zoom/pan is preserved.
    if (!continueRoute) {
      await _getCurrentLocationAndCenter(center: false);
    }

    if (_currentLocation != null) {
      await _fetchBuildingsIfNeeded(_currentLocation!);
      // Adjust the starting point away from any building before tracking begins.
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
        final rawPoint = LatLng(
          locationData.latitude!,
          locationData.longitude!,
        );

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
            });
          }
        }

        // All achievement checks happen inside AchievementService:
        // significant-movement tracking, patient_walker, and loop_master
        // (the heavy loop scan runs on a separate isolate via compute).
        final newAchievements = await _achievementService
            .checkAchievementsAsync(newPoint, _pathPoints);
        if (mounted && newAchievements.isNotEmpty) {
          setState(() {});
        }
        if (mounted &&
            _isTracking &&
            newAchievements.contains('patient_walker')) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted && _isTracking) {
              showMarkerNameDialog(
                context,
                currentLocation: _currentLocation,
                onAddMarker: _addMarker,
              );
            }
          });
        }
      }
    });
  }

  Future<void> _stopTracking() async {
    _durationTimer?.cancel();
    await _locationSubscription?.cancel();

    setState(() {
      _isTracking = false;
      _isPaused = false;
      _trackingStartTime = null;
    });
    _achievementService.resetTracking();
  }

  Future<void> _startNewTracking() async {
    setState(() {
      _isPaused = false;
      _pathPoints.clear();
      _rawPathPoints.clear();
      _previousPaths.clear();
      _roads.clear();
      _lastRoadFetchLocation = null;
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
          achievements: _achievementService.achievements,
          duration: _trackingDuration,
        ),
      ),
    );

    if (saved == true && mounted) {
      _trackingDuration = Duration.zero;
      _trackingDurationNotifier.value = _trackingDuration;
      _trackingStartTime = null;
      _achievementService.resetAchievements();
      _pathPoints.clear();
      _rawPathPoints.clear();
      _previousPaths.clear();
      _roads.clear();
      _lastRoadFetchLocation = null;
      _customMarkerData.clear();
      setState(() {});
      _showTopSnackBar('Journey saved');
    }
  }

  Future<void> _onResetPressed() async {
    await _stopTracking();
    _achievementService.resetAchievements();
    setState(() {
      _pathPoints.clear();
      _rawPathPoints.clear();
      _roads.clear();
      _lastRoadFetchLocation = null;
      _trackingDuration = Duration.zero;
      _trackingDurationNotifier.value = _trackingDuration;
      _customMarkerData.clear();
    });
  }

  Future<void> _fetchBuildingsIfNeeded(LatLng location) async {
    const double refetchDistanceMeters = 100.0;

    if (_lastBuildingFetchLocation != null) {
      final distance = const Distance().distance(
        _lastBuildingFetchLocation!,
        location,
      );
      if (distance < refetchDistanceMeters) return;
    }

    _lastBuildingFetchLocation = location;
    final buildings = await BuildingService.fetchBuildings(location);
    if (mounted) {
      _buildings = buildings;
    }
  }

  Future<void> _fetchRoadsIfNeeded(LatLng location) async {
    const double refetchDistanceMeters = 100.0;

    if (_lastRoadFetchLocation != null) {
      final distance = const Distance().distance(
        _lastRoadFetchLocation!,
        location,
      );
      if (distance < refetchDistanceMeters) return;
    }

    _lastRoadFetchLocation = location;
    final roads = await RoadSnapService.fetchNearbyWays(location);
    if (mounted) {
      _roads = roads;
    }
  }

  void _addMarker(LatLng position, String label) {
    setState(() {
      _customMarkerData.add(MarkerData(point: position, label: label));
    });
  }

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
                    achievementService: _achievementService,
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
                  achievements: _achievementService.achievements,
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
              ],
            ),
    );
  }
}
