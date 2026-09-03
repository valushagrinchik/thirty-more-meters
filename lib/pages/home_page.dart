import 'package:flutter/material.dart';
import 'package:thirty_more_meters/services/auth_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final MapController mapController = MapController();
  LatLng? _currentLocation;
  Location _location = Location();
  bool _hasPermission = false;

  AuthService get _authService => AuthService();

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final permission = await ph.Permission.location.request();
    setState(() {
      _hasPermission = permission == ph.PermissionStatus.granted;
    });

    if (_hasPermission) {
      await _getCurrentLocationAndCenter();
    }
  }

  Future<void> _getCurrentLocationAndCenter() async {
    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) return;
      }

      final locationData = await _location.getLocation();
      if (locationData.latitude != null && locationData.longitude != null) {
        final currentLocation = LatLng(locationData.latitude!, locationData.longitude!);
        setState(() {
          _currentLocation = currentLocation;
        });
        mapController.move(currentLocation, 15.0);
      }
    } catch (e) {
      // Handle location errors silently
    }
  }

  Future<void> _centerOnCurrentLocation() async {
    await _getCurrentLocationAndCenter();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thirty More Meters'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: Column(
        children: [
          // Top half - Map
          Expanded(
            flex: 1,
            child: !_hasPermission
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_disabled, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('Location permission required'),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () => _checkPermission(),
                          child: const Text('Grant Permission'),
                        ),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      FlutterMap(
                        mapController: mapController,
                        options: MapOptions(
                          initialCenter: _currentLocation ?? const LatLng(37.7749, -122.4194),
                          initialZoom: 15.0,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.thirty_more_meters',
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
                        ],
                      ),
                      // Center button
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: FloatingActionButton(
                          mini: true,
                          onPressed: _centerOnCurrentLocation,
                          backgroundColor: Colors.blue,
                          child: const Icon(Icons.my_location, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
          ),
          // Bottom half - Content
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Welcome, ${_authService.currentUser?.displayName ?? _authService.currentUser?.email}!',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
