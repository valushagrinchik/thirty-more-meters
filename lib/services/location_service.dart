import 'package:location/location.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'dart:async';

class LocationService {
  final Location _location = Location();
  StreamSubscription<LocationData>? _locationSubscription;
  
  Stream<LocationData>? get locationStream => _location.onLocationChanged;
  
  Future<bool> checkServiceEnabled() async {
    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
    }
    return serviceEnabled;
  }
  
  Future<PermissionStatus> checkPermission() async {
    return await _location.hasPermission();
  }
  
  Future<PermissionStatus> requestPermission() async {
    return await _location.requestPermission();
  }

  Future<bool> requestLocationPermission() async {
    final permission = await ph.Permission.location.request();
    return permission == ph.PermissionStatus.granted;
  }
  
  Future<LocationData?> getLocation() async {
    try {
      return await _location.getLocation();
    } catch (e) {
      return null;
    }
  }
  
  void enableBackgroundMode({required bool enable}) {
    _location.enableBackgroundMode(enable: enable);
  }

  Future<void> configureForTracking() async {
    await _location.changeSettings(
      accuracy: LocationAccuracy.high,
      interval: 5000, // ms — keep updates infrequent to avoid overloading the UI thread
      distanceFilter: 5.0, // meters — only significant moves produce new events
    );
  }
  
  void dispose() {
    _locationSubscription?.cancel();
  }
}
