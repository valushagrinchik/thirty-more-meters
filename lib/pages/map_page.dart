import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'dart:async';
import 'package:thirty_more_meters/services/auth_service.dart';
import 'package:thirty_more_meters/services/achievement_service.dart';
import 'package:thirty_more_meters/services/location_service.dart';
import 'package:thirty_more_meters/services/routing_service.dart';
import 'package:thirty_more_meters/services/building_service.dart';
import 'package:thirty_more_meters/services/save_service.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';
import 'package:thirty_more_meters/widgets/bottom_panel_widget.dart';
import 'package:thirty_more_meters/pages/journeys_list_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController mapController = MapController();
  List<LatLng> _pathPoints = [];
  List<List<LatLng>> _previousPaths = [];
  bool _isTracking = false;
  LatLng? _currentLocation;
  StreamSubscription<LocationData>? _locationSubscription;
  bool _hasPermission = false;
  LatLng? _lastSignificantLocation;
  DateTime? _lastMovementTime;
  bool _isStationary = false;
  DateTime? _trackingStartTime;
  Duration _trackingDuration = Duration.zero;
  Timer? _durationTimer;
  List<MarkerData> _customMarkerData = [];
  bool _hasPromptedForCurrentStationary = false;
  List<BuildingPolygon> _buildings = [];
  LatLng? _lastBuildingFetchLocation;
  bool _journeySaved = false;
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
    _locationService.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final permission = await ph.Permission.location.request();
    setState(() {
      _hasPermission = permission == ph.PermissionStatus.granted;
    });
    
    // Get current location when permission is granted
    if (_hasPermission) {
      _getCurrentLocationAndCenter();
    }
  }

  Future<void> _getCurrentLocationAndCenter() async {
    try {
      // Check if location service is enabled
      bool serviceEnabled = await _locationService.checkServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      final locationData = await _locationService.getLocation();
      if (locationData != null && locationData.latitude != null && locationData.longitude != null) {
        final currentLocation = LatLng(locationData.latitude!, locationData.longitude!);
        setState(() {
          _currentLocation = currentLocation;
        });
        // Center map on current location
        mapController.move(currentLocation, 15.0);
      }
    } catch (e) {
      // Handle location errors silently
    }
  }

  Future<void> _centerOnCurrentLocation() async {
    await _getCurrentLocationAndCenter();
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

    // Enable background mode
    _locationService.enableBackgroundMode(enable: true);

    setState(() {
      _isTracking = true;
      _isPaused = false;
      _journeySaved = false;
      if (!continueRoute) {
        _pathPoints.clear();
        _previousPaths.clear();
        _trackingStartTime = DateTime.now();
        _trackingDuration = Duration.zero;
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

    // Start duration timer
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _trackingStartTime != null) {
        setState(() {
          _trackingDuration = DateTime.now().difference(_trackingStartTime!);
        });
      }
    });

    // Get current location immediately when starting a new route and center the map.
    // When continuing we keep the current viewport so the user's zoom/pan is preserved.
    if (!continueRoute) {
      await _getCurrentLocationAndCenter();
    }

    if (_currentLocation != null) {
      await _fetchBuildingsIfNeeded(_currentLocation!);
      // Adjust the starting point away from any building before tracking begins.
      final adjusted = BuildingService.adjustPoint(_currentLocation!, _buildings);
      if (adjusted != _currentLocation) {
        _currentLocation = adjusted;
        if (mounted) setState(() {});
      }
      if (!continueRoute) {
        mapController.move(_currentLocation!, 15.0);
      }
    }

    _locationSubscription = _locationService.locationStream?.listen((LocationData locationData) async {
      if (!mounted) return;

      if (locationData.latitude != null && locationData.longitude != null) {
        final rawPoint = LatLng(locationData.latitude!, locationData.longitude!);

        // Ensure building data is loaded for the first point.
        if (_buildings.isEmpty) {
          await _fetchBuildingsIfNeeded(rawPoint);
        } else {
          unawaited(_fetchBuildingsIfNeeded(rawPoint));
        }

        // If the raw GPS point is inside a building, move it outside to keep
        // the walking path on the street/sidewalk/park.
        final newPoint = BuildingService.adjustPoint(rawPoint, _buildings);

        // Check for significant movement
        if (_lastSignificantLocation == null) {
          _lastSignificantLocation = newPoint;
          _lastMovementTime = DateTime.now();
        } else if (_achievementService.isSignificantMovement(_lastSignificantLocation!, newPoint)) {
          _lastSignificantLocation = newPoint;
          _lastMovementTime = DateTime.now();
          if (mounted) {
            setState(() {
              _isStationary = false;
              _hasPromptedForCurrentStationary = false;
            });
          }
        } else {
          // Check stationary achievement and marker prompt
          if (_achievementService.checkPatientWalker(_lastMovementTime) && !_hasPromptedForCurrentStationary && mounted) {
            setState(() {
              _isStationary = true;
              _hasPromptedForCurrentStationary = true;
            });
            // Show dialog directly without build method
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted && _hasPromptedForCurrentStationary) {
                _showMarkerDialog(context);
              }
            });
          }
        }

        // Use the building-adjusted point so the path stays outside buildings.
        List<LatLng> routePoints = [newPoint];
        if (_pathPoints.isNotEmpty) {
          final lastPoint = _pathPoints.last;
          routePoints = await _routingService.getRoutePoints(lastPoint, newPoint);
        }

        if (mounted) {
          setState(() {
            _currentLocation = newPoint;
            _pathPoints.addAll(routePoints);
          });
        }
        
        // Check for achievements
        _achievementService.checkLoopMaster(_pathPoints, _pathPoints, _previousPaths);
        if (mounted) {
          setState(() {}); // Update UI with new achievements
        }
      }
    });
  }

  Future<void> _stopTracking() async {
    _durationTimer?.cancel();
    await _locationSubscription?.cancel();
    
    setState(() {
      _isTracking = false;
      _lastSignificantLocation = null;
      _lastMovementTime = null;
      _isStationary = false;
      _trackingStartTime = null;
      _hasPromptedForCurrentStationary = false;
    });
  }

  Future<void> _startNewTracking() async {
    setState(() {
      _isPaused = false;
      _journeySaved = false;
      _pathPoints.clear();
      _previousPaths.clear();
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

  Future<void> _stopAndSave() async {
    await _stopTracking();
    setState(() {
      _isPaused = true;
    });
    final saved = await _saveJourney();
    if (saved && mounted) {
      setState(() {
        _isPaused = false;
      });
    }
  }

  Future<void> _fetchBuildingsIfNeeded(LatLng location) async {
    const double refetchDistanceMeters = 100.0;

    if (_lastBuildingFetchLocation != null) {
      final distance = const Distance().distance(_lastBuildingFetchLocation!, location);
      if (distance < refetchDistanceMeters) return;
    }

    _lastBuildingFetchLocation = location;
    final buildings = await BuildingService.fetchBuildings(location);
    if (mounted) {
      _buildings = buildings;
    }
  }

  void _addMarker(LatLng position, String label) {
    setState(() {
      _customMarkerData.add(MarkerData(point: position, label: label));
    });
  }

  void _showTopSnackBar(String message, {Duration duration = const Duration(seconds: 2)}) {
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

  Future<bool> _saveJourney() async {
    if (_pathPoints.isEmpty) return false;

    try {
      _achievementService.achievements.add('journey_end');
      final saved = await SaveService.saveJourney(
        pathPoints: _pathPoints,
        duration: _trackingDuration,
        markers: _customMarkerData,
        achievements: _achievementService.achievements,
      );
      if (saved) {
        _journeySaved = true;
        _trackingDuration = Duration.zero;
        _trackingStartTime = null;
        _achievementService.resetAchievements();
        _pathPoints.clear();
        _previousPaths.clear();
        _customMarkerData.clear();
      } else {
        _achievementService.achievements.remove('journey_end');
      }
      if (mounted) {
        setState(() {});
        _showTopSnackBar(saved ? 'Journey saved' : 'Failed to save journey');
      }
      return saved;
    } catch (e) {
      _achievementService.achievements.remove('journey_end');
      if (mounted) {
        _showTopSnackBar('Error saving journey: $e');
      }
      return false;
    }
  }

  void _showMarkerDialog(BuildContext context) {
    TextEditingController controller = TextEditingController();
    
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                spreadRadius: 5,
                blurRadius: 15,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add Marker',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'You\'ve been stationary for 30+ seconds. Would you like to add a marker here?',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Marker label',
                  hintText: 'e.g., Rest stop, Interesting place',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text('Skip'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (controller.text.isNotEmpty && _currentLocation != null) {
                        _addMarker(_currentLocation!, controller.text);
                      }
                      Navigator.of(context).pop();
                    },
                    child: const Text('Add Marker'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: !_hasPermission
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_disabled, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Location permission required',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('Please grant location permission to use tracking'),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _checkPermission(),
                    child: Text('Grant Permission'),
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                // Map
                Positioned.fill(
                  child: MapWidget(
                    mapController: mapController,
                    currentLocation: _currentLocation,
                    pathPoints: _pathPoints,
                    customMarkers: _buildMarkers(),
                    onCenterLocation: _centerOnCurrentLocation,
                    achievementService: _achievementService,
                  ),
                ),
                // Bottom panel with overlay
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: BottomPanelWidget(
                    isTracking: _isTracking,
                    isPaused: _isPaused,
                    trackingDuration: _trackingDuration,
                    onStart: _startNewTracking,
                    onPause: _pauseTracking,
                    onContinue: _resumeTracking,
                    onStop: _stopAndSave,
                    userName: _authService.currentUser?.displayName ?? _authService.currentUser?.email ?? 'User',
                    achievements: _achievementService.achievements,
                  ),
                ),
                // Link to saved journeys
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  right: 16,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white,
                    child: IconButton(
                      icon: const Icon(Icons.list, color: Colors.blue),
                      tooltip: 'Saved Journeys',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const JourneysListPage(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
