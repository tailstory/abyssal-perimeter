import 'package:flame/components.dart';

/// A polyline the enemies follow, measured by distance travelled.
class TrenchPath {
  final List<Vector2> points;
  final List<double> _cumulative = [0];

  TrenchPath(this.points) {
    for (var i = 1; i < points.length; i++) {
      _cumulative.add(_cumulative.last + points[i - 1].distanceTo(points[i]));
    }
  }

  double get length => _cumulative.last;

  /// World position after travelling [d] units along the path.
  Vector2 positionAt(double d) {
    if (d <= 0) return points.first.clone();
    for (var i = 1; i < points.length; i++) {
      if (d <= _cumulative[i]) {
        final segLen = _cumulative[i] - _cumulative[i - 1];
        final t = (d - _cumulative[i - 1]) / segLen;
        return points[i - 1] + (points[i] - points[i - 1]) * t;
      }
    }
    return points.last.clone();
  }

  /// Direction of travel at distance [d] (unit vector).
  Vector2 directionAt(double d) {
    for (var i = 1; i < points.length; i++) {
      if (d <= _cumulative[i]) {
        return (points[i] - points[i - 1]).normalized();
      }
    }
    return (points.last - points[points.length - 2]).normalized();
  }

  /// Shortest distance from [p] to the path's centre line.
  double distanceTo(Vector2 p) {
    var best = double.infinity;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final ab = b - a;
      final t = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
      final d = p.distanceTo(a + ab * t);
      if (d < best) best = d;
    }
    return best;
  }
}
