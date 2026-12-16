import 'dart:ui';

/// Groups map pins that would overlap on screen (BLM-T-0046: many places
/// near Doha). Greedy: each pin joins the first group whose centre is
/// closer than [minDistance] logical pixels, else starts a new group. The
/// group centre is the average of its pins. Pure: unit tested.
///
/// Returns groups of indexes into [points], in the order first seen.
List<List<int>> groupOverlappingPins(
  List<Offset> points, {
  double minDistance = 44,
}) {
  final List<List<int>> groups = <List<int>>[];
  final List<Offset> centres = <Offset>[];
  for (int i = 0; i < points.length; i++) {
    int? joined;
    for (int g = 0; g < groups.length; g++) {
      if ((centres[g] - points[i]).distance < minDistance) {
        joined = g;
        break;
      }
    }
    if (joined == null) {
      groups.add(<int>[i]);
      centres.add(points[i]);
    } else {
      final List<int> group = groups[joined]..add(i);
      centres[joined] =
          centres[joined] +
          (points[i] - centres[joined]) / group.length.toDouble();
    }
  }
  return groups;
}

/// The centre of a group of points.
Offset groupCentre(List<Offset> points, List<int> group) {
  Offset sum = Offset.zero;
  for (final int i in group) {
    sum += points[i];
  }
  return sum / group.length.toDouble();
}
