import 'package:location/location.dart';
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
  
  void dispose() {
    _locationSubscription?.cancel();
  }
}
