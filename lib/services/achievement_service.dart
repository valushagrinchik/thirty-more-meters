import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';
import 'dart:math' as math;

class AchievementService {
  final List<String> _achievements = [];
  LatLng? _lastLoopMasterCheckLocation;
  bool _loopMasterWasOutside = false;
  DateTime? _patientWalkerEarnedFor;
  LatLng? _lastSignificantLocation;
  DateTime? _lastMovementTime;

  static const double _minLoopDistanceMeters = 100.0;
  static const double _loopMasterThresholdMeters = 30.0;
  static const double _loopMasterCheckSpacingMeters = 50.0;

  List<String> get achievements => _achievements;

  // Stationary detection
  bool isSignificantMovement(LatLng point1, LatLng point2) {
    // Calculate distance between two points (in meters)
    const double earthRadius = 6371000; // meters
    double lat1Rad = point1.latitude * (math.pi / 180);
    double lat2Rad = point2.latitude * (math.pi / 180);
    double deltaLat = (point2.latitude - point1.latitude) * (math.pi / 180);
    double deltaLon = (point2.longitude - point1.longitude) * (math.pi / 180);

    double a =
        math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1Rad) *
            math.cos(lat2Rad) *
            math.pow(math.sin(deltaLon / 2), 2);
    double c = 2 * math.asin(math.sqrt(a));

    double distance = earthRadius * c;
    return distance > 5; // Consider movement significant if > 5 meters
  }

  /// Called on each new location point.
  /// - Tracks significant movement vs stationary periods.
  /// - Grants `patient_walker` when the user stays still > 30 s.
  /// - Grants `loop_master` via [checkLoopMasterAsync] (uses [compute]).
  ///
  /// Returns the list of achievement ids earned during this call.
  Future<List<String>> checkAchievementsAsync(
    LatLng newPoint,
    List<LatLng> currentPath,
  ) async {
    final newAchievements = <String>[];

    // Update significant-movement bookkeeping.
    if (_lastSignificantLocation == null) {
      _lastSignificantLocation = newPoint;
      _lastMovementTime = DateTime.now();
    } else if (isSignificantMovement(_lastSignificantLocation!, newPoint)) {
      _lastSignificantLocation = newPoint;
      _lastMovementTime = DateTime.now();
    } else {
      // No significant movement — check patient_walker readiness.
      if (isPatientWalkerReady(_lastMovementTime)) {
        grantPatientWalker(_lastMovementTime!);
        newAchievements.add('patient_walker');
      }
    }

    // Check loop_master (async). Pass the full path including the new point.
    final fullPath = [...currentPath, newPoint];
    if (await checkLoopMasterAsync(fullPath)) {
      newAchievements.add('loop_master');
    }

    return newAchievements;
  }

  // Check for loop master achievement.
  // Triggers each time the user returns close to the start of the current
  // route after having walked at least [minLoopDistanceMeters] away from it.
  // The heavy O(n) scan is offloaded to a separate isolate via [compute].
  Future<bool> checkLoopMasterAsync(List<LatLng> currentPath) async {
    if (currentPath.length < 5) return false;

    final startPoint = currentPath.first;
    final currentPoint = currentPath.last;
    final distance = const Distance();

    // Throttle heavy checks by distance from the last check location.
    if (_lastLoopMasterCheckLocation != null) {
      final d = distance.distance(_lastLoopMasterCheckLocation!, currentPoint);
      if (d < _loopMasterCheckSpacingMeters) return false;
    }
    _lastLoopMasterCheckLocation = currentPoint;

    // Offload the O(n) scan to a separate isolate.
    final startAsDoubles = [startPoint.latitude, startPoint.longitude];
    final pathAsDoubles = currentPath
        .map((p) => [p.latitude, p.longitude])
        .toList();
    final maxDistance = await compute(_computeMaxDistance, [
      startAsDoubles,
      pathAsDoubles,
    ]);

    // Track whether the user has left the start area since the last trigger.
    final currentDistance = distance.distance(startPoint, currentPoint);
    if (currentDistance > _loopMasterThresholdMeters) {
      _loopMasterWasOutside = true;
      return false;
    }

    // Trigger only after leaving and then returning to the start area.
    if (_loopMasterWasOutside && maxDistance >= _minLoopDistanceMeters) {
      _loopMasterWasOutside = false;
      _achievements.add('loop_master');
      return true;
    }

    return false;
  }

  // Check if patient walker achievement is ready to be earned.
  // Can be earned multiple times: once for each stationary period that
  // follows a period of movement.
  bool isPatientWalkerReady(DateTime? lastMovementTime) {
    if (lastMovementTime == null) return false;
    if (_patientWalkerEarnedFor == lastMovementTime) return false;

    final stationaryDuration = DateTime.now().difference(lastMovementTime);
    return stationaryDuration.inSeconds > 30;
  }

  // Grant the patient walker achievement for the given still period.
  void grantPatientWalker(DateTime lastMovementTime) {
    _patientWalkerEarnedFor = lastMovementTime;
    _achievements.add('patient_walker');
  }

  // Reset tracking-related state without clearing the achievement list.
  void resetTracking() {
    _lastSignificantLocation = null;
    _lastMovementTime = null;
    _patientWalkerEarnedFor = null;
    _lastLoopMasterCheckLocation = null;
    _loopMasterWasOutside = false;
  }

  // Reset achievements (for testing or new session)
  void resetAchievements() {
    _achievements.clear();
    resetTracking();
  }

  // Check if achievement is earned
  bool hasAchievement(String achievementId) {
    return _achievements.contains(achievementId);
  }
}

// Top-level function used by [compute]. It takes `[startAsDoubles, pathAsDoubles]`
// and returns the maximum distance from `start` to any point in `path`.
double _computeMaxDistance(List<dynamic> args) {
  final start = LatLng(args[0][0], args[0][1]);
  final path = args[1].map((p) => LatLng(p[0], p[1])).toList();
  const distance = Distance();
  double maxDistance = 0.0;
  for (final point in path) {
    final d = distance.distance(start, point);
    if (d > maxDistance) maxDistance = d;
  }
  return maxDistance;
}
