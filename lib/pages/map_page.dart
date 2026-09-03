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
import 'package:thirty_more_meters/services/save_service.dart';
import 'package:thirty_more_meters/widgets/map_widget.dart';
import 'package:thirty_more_meters/widgets/bottom_panel_widget.dart';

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

    // Get current location immediately when starting tracking
    await _getCurrentLocationAndCenter();

    _locationSubscription = _locationService.locationStream?.listen((LocationData locationData) async {
      if (!mounted) return;
      
      if (locationData.latitude != null && locationData.longitude != null) {
        final newPoint = LatLng(locationData.latitude!, locationData.longitude!);
        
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
        
        // Get road-based route from last point to new point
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
        
        // Center map on current location
        mapController.move(newPoint, 15.0);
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

  Future<void> _toggleTracking() async {
    if (_isTracking) {
      await _stopTracking();
    } else if (_pathPoints.isNotEmpty) {
      await _startTracking(continueRoute: true);
    } else {
      await _startTracking();
    }
  }

  void _addMarker(LatLng position, String label) {
    setState(() {
      _customMarkerData.add(MarkerData(point: position, label: label));
    });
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
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(label),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: const Icon(Icons.location_on, color: Colors.orange, size: 32),
        ),
      );
    }).toList();
  }

  Future<void> _saveJourney() async {
    if (_pathPoints.isEmpty) return;

    try {
      final saved = await SaveService.saveJourney(
        pathPoints: _pathPoints,
        duration: _trackingDuration,
        markers: _customMarkerData,
      );
      if (saved) {
        _achievementService.achievements.add('journey_end');
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(saved ? 'Journey saved' : 'Failed to save journey'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving journey: $e'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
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
                    trackingDuration: _trackingDuration,
                    onStartStopTracking: _toggleTracking,
                    onSave: _saveJourney,
                    canSave: _pathPoints.isNotEmpty,
                    userName: _authService.currentUser?.displayName ?? _authService.currentUser?.email ?? 'User',
                    achievements: _achievementService.achievements,
                  ),
                ),
              ],
            ),
    );
  }
}
