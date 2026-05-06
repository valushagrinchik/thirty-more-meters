import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController mapController = MapController();
  List<LatLng> _pathPoints = [];
  bool _isTracking = false;
  LatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    print('MapPage: MapController initialized');
  }

  void _startTracking() {
    setState(() {
      _isTracking = true;
      _pathPoints.clear();
    });
    
    // Simulate location updates for testing
    _simulateLocationUpdates();
  }

  void _stopTracking() {
    setState(() {
      _isTracking = false;
    });
  }

  void _simulateLocationUpdates() {
    if (!_isTracking) return;
    
    // Simulate location updates every 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (_isTracking) {
        final newPoint = LatLng(
          37.7749 + (_pathPoints.length * 0.001), // Simulate movement
          -122.4194 + (_pathPoints.length * 0.001),
        );
        
        setState(() {
          _currentLocation = newPoint;
          _pathPoints.add(newPoint);
        });
        
        // Center map on current location
        mapController.move(newPoint, 15.0);
        
        // Continue simulating
        _simulateLocationUpdates();
      }
    });
  }

  void _clearPath() {
    setState(() {
      _pathPoints.clear();
      _currentLocation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Tracking'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
            onPressed: _isTracking ? _stopTracking : _startTracking,
          ),
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: _clearPath,
          ),
        ],
      ),
      body: FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter: const LatLng(37.7749, -122.4194),
          initialZoom: 15.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.app',
          ),
          if (_currentLocation != null)
            MarkerLayer(
              markers: [
                Marker(
                  point: _currentLocation!,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
              ],
            ),
          if (_pathPoints.isNotEmpty)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: _pathPoints,
                  strokeWidth: 4.0,
                  color: Colors.blue,
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: _isTracking
          ? Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_searching,
                    color: Colors.white,
                    size: 16,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Tracking',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
