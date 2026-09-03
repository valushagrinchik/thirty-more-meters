import 'package:latlong2/latlong.dart';
import 'dart:math' as math;

class AchievementService {
  final Set<String> _achievements = {};
  
  Set<String> get achievements => _achievements;
  
  // Path intersection detection
  bool checkPathIntersection(List<LatLng> newPath, List<LatLng> currentPath, List<List<LatLng>> previousPaths) {
    if (currentPath.length < 3) return false;
    
    // Check if new segment intersects with any existing segment
    if (newPath.length >= 2) {
      final lastPoint = newPath[newPath.length - 1];
      final secondLastPoint = newPath[newPath.length - 2];
      
      // Check intersection with previous paths
      for (var path in previousPaths) {
        for (int i = 0; i < path.length - 1; i++) {
          if (_segmentsIntersect(
            secondLastPoint.latitude, secondLastPoint.longitude,
            lastPoint.latitude, lastPoint.longitude,
            path[i].latitude, path[i].longitude,
            path[i + 1].latitude, path[i + 1].longitude,
          )) {
            return true;
          }
        }
      }
      
      // Check intersection with current path (excluding recent segments)
      for (int i = 0; i < currentPath.length - 3; i++) {
        if (_segmentsIntersect(
          secondLastPoint.latitude, secondLastPoint.longitude,
          lastPoint.latitude, lastPoint.longitude,
          currentPath[i].latitude, currentPath[i].longitude,
          currentPath[i + 1].latitude, currentPath[i + 1].longitude,
        )) {
          return true;
        }
      }
    }
    return false;
  }

  bool _segmentsIntersect(double x1, double y1, double x2, double y2,
                           double x3, double y3, double x4, double y4) {
    // Simple line segment intersection check
    double denom = (y4 - y3) * (x2 - x1) - (x4 - x3) * (y2 - y1);
    if (denom == 0) return false;
    
    double ua = ((x4 - x3) * (y1 - y3) - (y4 - y3) * (x1 - x3)) / denom;
    double ub = ((x2 - x1) * (y1 - y3) - (y2 - y1) * (x1 - x3)) / denom;
    
    return (ua >= 0 && ua <= 1 && ub >= 0 && ub <= 1);
  }

  // Stationary detection
  bool isSignificantMovement(LatLng point1, LatLng point2) {
    // Calculate distance between two points (in meters)
    const double earthRadius = 6371000; // meters
    double lat1Rad = point1.latitude * (math.pi / 180);
    double lat2Rad = point2.latitude * (math.pi / 180);
    double deltaLat = (point2.latitude - point1.latitude) * (math.pi / 180);
    double deltaLon = (point2.longitude - point1.longitude) * (math.pi / 180);

    double a = math.pow(math.sin(deltaLat / 2), 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) *
        math.pow(math.sin(deltaLon / 2), 2);
    double c = 2 * math.asin(math.sqrt(a));

    double distance = earthRadius * c;
    return distance > 5; // Consider movement significant if > 5 meters
  }

  // Check for loop master achievement
  void checkLoopMaster(List<LatLng> newPath, List<LatLng> currentPath, List<List<LatLng>> previousPaths) {
    if (checkPathIntersection(newPath, currentPath, previousPaths)) {
      _achievements.add('loop_master');
    }
  }

  // Check for patient walker achievement
  bool checkPatientWalker(DateTime? lastMovementTime) {
    if (lastMovementTime == null) return false;
    
    final stationaryDuration = DateTime.now().difference(lastMovementTime);
    if (stationaryDuration.inSeconds > 30 && !_achievements.contains('patient_walker')) {
      _achievements.add('patient_walker');
      return true;
    }
    return false;
  }

  // Reset achievements (for testing or new session)
  void resetAchievements() {
    _achievements.clear();
  }

  // Check if achievement is earned
  bool hasAchievement(String achievementId) {
    return _achievements.contains(achievementId);
  }
}
