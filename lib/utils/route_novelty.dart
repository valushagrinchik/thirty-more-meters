import 'dart:math' as math;
import 'package:latlong2/latlong.dart';

/// Measures how much of a route covers territory never visited in
/// previous routes, using a spatial grid for O(1) proximity lookups.
class RouteNovelty {
  static const _metersPerDegLat = 111320.0;

  /// Returns meters of [current] whose segments' midpoints are more than
  /// [thresholdMeters] away from every point in [previous].
  static double newMeters(
    List<LatLng> current,
    List<LatLng> previous, {
    double thresholdMeters = 30,
  }) {
    if (current.length < 2) return 0;
    if (previous.isEmpty) {
      const distance = Distance();
      var total = 0.0;
      for (var i = 1; i < current.length; i++) {
        total += distance.as(LengthUnit.Meter, current[i - 1], current[i]);
      }
      return total;
    }

    final flags = noveltyFlags(
      current,
      previous,
      thresholdMeters: thresholdMeters,
    );
    const distance = Distance();
    var newTotal = 0.0;
    for (var i = 0; i < flags.length; i++) {
      if (flags[i]) {
        newTotal += distance.as(LengthUnit.Meter, current[i], current[i + 1]);
      }
    }
    return newTotal;
  }

  /// Per-segment flags: `true` when the segment's midpoint is more than
  /// [thresholdMeters] away from every point in [previous].
  /// Length is `current.length - 1`.
  static List<bool> noveltyFlags(
    List<LatLng> current,
    List<LatLng> previous, {
    double thresholdMeters = 30,
  }) {
    if (current.length < 2) return const [];
    if (previous.isEmpty) {
      return List<bool>.filled(current.length - 1, true);
    }

    final refLat = previous.first.latitude * math.pi / 180;
    final metersPerDegLng = _metersPerDegLat * math.cos(refLat).abs();
    final cell = thresholdMeters;

    // Bucket previous points into a meter-scaled grid.
    final grid = <int, List<math.Point<double>>>{};
    double mx(LatLng p) => p.longitude * metersPerDegLng;
    double my(LatLng p) => p.latitude * _metersPerDegLat;
    int key(double x, double y) => (x ~/ cell) * 100000 + (y ~/ cell);
    for (final p in previous) {
      final x = mx(p);
      final y = my(p);
      grid.putIfAbsent(key(x, y), () => []).add(math.Point(x, y));
    }

    bool nearPrevious(LatLng p) {
      final x = mx(p);
      final y = my(p);
      final cx = x ~/ cell;
      final cy = y ~/ cell;
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          final bucket = grid[(cx + dx) * 100000 + (cy + dy)];
          if (bucket == null) continue;
          for (final o in bucket) {
            final ddx = o.x - x;
            final ddy = o.y - y;
            if (ddx * ddx + ddy * ddy <= cell * cell) return true;
          }
        }
      }
      return false;
    }

    return List<bool>.generate(current.length - 1, (i) {
      final a = current[i];
      final b = current[i + 1];
      final mid = LatLng(
        (a.latitude + b.latitude) / 2,
        (a.longitude + b.longitude) / 2,
      );
      return !nearPrevious(mid);
    });
  }
}
