import 'dart:math';

import 'package:flame/components.dart';

import 'map_data.dart';

/// One directed driving lane of the town road network.
///
/// A highway lane runs east (+1) or west (-1) along [kHighwayTops]; a street
/// lane runs south (+1) or north (-1) along [kVerticalStreetLefts]. The
/// coordinate along the lane is x for a highway and y for a street.
class RoadLane {
  final bool vertical;
  final int roadIndex;
  final int dir;

  const RoadLane(this.vertical, this.roadIndex, this.dir);

  double get length => vertical ? kWorldHeight : kWorldWidth;

  /// World x (street) or y (highway) of the lane centre.
  double get laneCoord => vertical
      ? crossLaneCenterX(kVerticalStreetLefts[roadIndex], dir)
      : laneCenterY(kHighwayTops[roadIndex], dir);

  Vector2 pointAt(double along) =>
      vertical ? Vector2(laneCoord, along) : Vector2(along, laneCoord);

  double alongOf(Vector2 point) => vertical ? point.y : point.x;

  /// Unit vector of this lane's driving direction.
  Vector2 get directionVector =>
      vertical ? Vector2(0, dir.toDouble()) : Vector2(dir.toDouble(), 0);

  /// The lane going the opposite way on the same road.
  RoadLane get opposite => RoadLane(vertical, roadIndex, -dir);

  /// True when [other] is the opposite-direction lane of the same road.
  bool isOppositeOf(RoadLane other) =>
      vertical == other.vertical &&
      roadIndex == other.roadIndex &&
      dir == -other.dir;

  /// Distance driven forward along this lane from [from] to [to], wrapping
  /// around the world edge like traffic does. Always in [0, [length]).
  double forwardDistance(double from, double to) {
    final raw = (to - from) * dir;
    final len = length;
    final m = raw % len;
    return m < 0 ? m + len : m;
  }

  /// Distance driven forward from [from] to [to] without leaving the road.
  /// Returns null when [to] is behind [from] or outside [0, [length]].
  double? distanceAhead(double from, double to) {
    const eps = 0.001;
    if (from < -eps || from > length + eps) return null;
    if (to < -eps || to > length + eps) return null;
    final raw = (to - from) * dir;
    if (raw < -eps) return null;
    return max(0.0, raw);
  }

  @override
  bool operator ==(Object other) =>
      other is RoadLane &&
      other.vertical == vertical &&
      other.roadIndex == roadIndex &&
      other.dir == dir;

  @override
  int get hashCode => Object.hash(vertical, roadIndex, dir);

  @override
  String toString() =>
      '${vertical ? 'street[$roadIndex]' : 'highway[$roadIndex]'}'
      '${dir > 0 ? '+' : '-'}';
}

/// One straight drive along a lane. U-turn curves are part of the route
/// [VehicleRoute.path] instead of a straight lane leg.
class RouteLeg {
  final RoadLane lane;
  final double fromAlong;
  final double toAlong;

  const RouteLeg({
    required this.lane,
    required this.fromAlong,
    required this.toAlong,
  });

  double get distance => max(0.0, (toAlong - fromAlong) * lane.dir);

  @override
  String toString() =>
      'RouteLeg($lane, ${fromAlong.toStringAsFixed(1)} -> '
      '${toAlong.toStringAsFixed(1)})';
}

/// A complete drive from a start point to an end point. It is a list of
/// straight lane legs joined by smooth turns at road junctions and U-turns,
/// stored as a sampled [path] in world coordinates.
class VehicleRoute {
  final List<RouteLeg> legs;
  final RoadLane startLane;
  final RoadLane endLane;

  /// Actual world coordinate along [endLane] where the route finishes.
  final double endAlong;

  /// Smooth world-space path from the pickup point to the drop-off point.
  /// The first point is the pickup and the last point is the drop-off.
  final List<Vector2> path;

  final List<double> _cumulative;

  /// Total driving distance along [path].
  final double distance;

  VehicleRoute._(
    this._cumulative, {
    required this.legs,
    required this.startLane,
    required this.endLane,
    required this.endAlong,
    required this.path,
    required this.distance,
  });

  factory VehicleRoute({
    required List<RouteLeg> legs,
    required RoadLane startLane,
    required RoadLane endLane,
    required double endAlong,
    required List<Vector2> path,
  }) {
    final points = List<Vector2>.unmodifiable(
      path.map((p) => p.clone()).toList(),
    );
    final cumulative = <double>[0.0];
    for (var i = 1; i < points.length; i++) {
      cumulative.add(cumulative.last + points[i].distanceTo(points[i - 1]));
    }
    return VehicleRoute._(
      List<double>.unmodifiable(cumulative),
      legs: List<RouteLeg>.unmodifiable(legs),
      startLane: startLane,
      endLane: endLane,
      endAlong: endAlong,
      path: points,
      distance: cumulative.isEmpty ? 0 : cumulative.last,
    );
  }

  bool get isEmpty => distance <= 0.01;

  Vector2 get startPoint => path.first.clone();
  Vector2 get endPoint => path.last.clone();

  /// World point [d] units along the path from the start.
  Vector2 pointAtDistance(double d) {
    if (path.length == 1 || d <= 0) return path.first.clone();
    if (d >= distance) return path.last.clone();
    final i = _segmentIndexAt(d);
    final segLen = _cumulative[i + 1] - _cumulative[i];
    final t = segLen <= 1e-9 ? 0.0 : (d - _cumulative[i]) / segLen;
    final a = path[i];
    final b = path[i + 1];
    return Vector2(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
  }

  /// Unit direction of travel [d] units along the path.
  Vector2 headingAtDistance(double d) {
    if (path.length < 2) return Vector2(1, 0);
    final i = _segmentIndexAt(d);
    final a = path[i];
    final b = path[i + 1];
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final len = sqrt(dx * dx + dy * dy);
    if (len > 1e-6) return Vector2(dx / len, dy / len);
    // Fall back to the nearest non-zero segment.
    for (var j = i - 1; j >= 0; j--) {
      final ex = path[j + 1].x - path[j].x;
      final ey = path[j + 1].y - path[j].y;
      final el = sqrt(ex * ex + ey * ey);
      if (el > 1e-6) return Vector2(ex / el, ey / el);
    }
    for (var j = i + 1; j + 1 < path.length; j++) {
      final ex = path[j + 1].x - path[j].x;
      final ey = path[j + 1].y - path[j].y;
      final el = sqrt(ex * ex + ey * ey);
      if (el > 1e-6) return Vector2(ex / el, ey / el);
    }
    return Vector2(1, 0);
  }

  int _segmentIndexAt(double d) {
    var lo = 0;
    var hi = _cumulative.length - 1;
    while (lo + 1 < hi) {
      final mid = (lo + hi) >> 1;
      if (_cumulative[mid] <= d) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo.clamp(0, path.length - 2);
  }
}

class _Transition {
  final RoadLane lane;
  final double along;
  final double cost;

  const _Transition(this.lane, this.along, this.cost);
}

class _Node {
  final RoadLane lane;
  final double along;
  final double dist;
  final _Node? parent;

  const _Node(this.lane, this.along, this.dist, this.parent);

  String get key =>
      '${lane.vertical ? 'V' : 'H'}${lane.roadIndex}:${lane.dir}'
      '@${(along * 100).round()}';
}

/// Extra route cost for a U-turn, so routes prefer normal turns at junctions
/// when both options are reasonable.
const double _uturnCost = 220.0;

/// Distance to pull forward on the correct lane after a turnaround at the
/// destination, so the vehicle stops facing the right way instead of
/// stopping in the middle of the U-turn.
const double _uturnLead = 120.0;

List<_Transition> _transitionsFrom(RoadLane lane, double along) {
  final out = <_Transition>[];
  if (!lane.vertical) {
    // Highway lane: it can turn onto either street at any junction ahead.
    for (var s = 0; s < kVerticalStreetLefts.length; s++) {
      for (final vdir in const [1, -1]) {
        final target = RoadLane(true, s, vdir);
        final turnX = target.laneCoord;
        final d = lane.distanceAhead(along, turnX);
        if (d == null) continue;
        out.add(_Transition(target, lane.laneCoord, d));
      }
    }
  } else {
    // Street lane: it can turn onto any highway at any junction ahead.
    for (var h = 0; h < kHighwayTops.length; h++) {
      for (final hdir in const [1, -1]) {
        final target = RoadLane(false, h, hdir);
        final turnY = target.laneCoord;
        final d = lane.distanceAhead(along, turnY);
        if (d == null) continue;
        out.add(_Transition(target, lane.laneCoord, d));
      }
    }
  }
  // A bus can also turn around on its own road at this point.
  out.add(_Transition(lane.opposite, along, _uturnCost));
  return out;
}

class _PathSeg {
  final Vector2 a;
  final Vector2 b;
  final bool uturn;
  final Vector2 startDir;
  final Vector2 endDir;

  const _PathSeg({
    required this.a,
    required this.b,
    required this.uturn,
    required this.startDir,
    required this.endDir,
  });
}

/// Finds the shortest road-network route from [startLane] at [startAlong] to
/// [goalLane] at [goalAlong]. Returns null only when no route exists or the
/// trip has zero length.
///
/// Routes stay inside the town: they never wrap across the world edges.
/// When the destination is behind the vehicle or on the opposite lane, the
/// route turns around smoothly (at a junction or on the road) instead of
/// teleporting to the other side of the map.
VehicleRoute? planRoadRoute({
  required RoadLane startLane,
  required double startAlong,
  required RoadLane goalLane,
  required double goalAlong,
}) {
  if (startAlong < -0.001 ||
      startAlong > startLane.length + 0.001 ||
      goalAlong < -0.001 ||
      goalAlong > goalLane.length + 0.001) {
    return null;
  }
  final start = _Node(startLane, startAlong, 0, null);
  final nodes = <String, _Node>{start.key: start};
  final open = <String>{start.key};

  while (open.isNotEmpty) {
    String? bestKey;
    var bestDist = double.infinity;
    for (final key in open) {
      final d = nodes[key]!.dist;
      if (d < bestDist) {
        bestDist = d;
        bestKey = key;
      }
    }
    if (bestKey == null) break;
    open.remove(bestKey);
    final current = nodes[bestKey]!;
    for (final step in _transitionsFrom(current.lane, current.along)) {
      final nextDist = current.dist + step.cost;
      final next = _Node(step.lane, step.along, nextDist, current);
      final existing = nodes[next.key];
      if (existing == null || nextDist < existing.dist - 1e-6) {
        nodes[next.key] = next;
        open.add(next.key);
      }
    }
  }

  _Node? bestNode;
  var bestTotal = double.infinity;
  var bestViaOpposite = false;
  for (final node in nodes.values) {
    if (node.lane == goalLane) {
      final extra = goalLane.distanceAhead(node.along, goalAlong);
      if (extra == null) continue;
      final total = node.dist + extra;
      if (total > 0.01 && total < bestTotal - 1e-6) {
        bestTotal = total;
        bestNode = node;
        bestViaOpposite = false;
      }
    } else if (node.lane.isOppositeOf(goalLane)) {
      final extra = node.lane.distanceAhead(node.along, goalAlong);
      if (extra == null) continue;
      final total = node.dist + extra + _uturnCost;
      if (total > 0.01 && total < bestTotal - 1e-6) {
        bestTotal = total;
        bestNode = node;
        bestViaOpposite = true;
      }
    }
  }
  if (bestNode == null) return null;

  // Walk back from the goal state to the start state.
  final chain = <_Node>[];
  for (_Node? n = bestNode; n != null; n = n.parent) {
    chain.add(n);
  }
  chain.setAll(0, chain.reversed.toList());

  final last = chain.last;
  if (bestViaOpposite) {
    final oppLane = goalLane.opposite;
    var turnAlong = goalAlong - goalLane.dir * _uturnLead;
    turnAlong = turnAlong.clamp(20.0, goalLane.length - 20.0).toDouble();
    if (oppLane.distanceAhead(last.along, turnAlong) == null) {
      // The preferred turnaround spot is behind the node: turn at the node.
      turnAlong = last.along;
    }
    if (goalLane.distanceAhead(turnAlong, goalAlong) == null) {
      turnAlong = goalAlong;
    }
    if (last.lane != oppLane || (last.along - turnAlong).abs() > 0.001) {
      chain.add(_Node(oppLane, turnAlong, bestTotal, last));
    }
    if (chain.last.lane != goalLane ||
        (chain.last.along - turnAlong).abs() > 0.001) {
      chain.add(_Node(goalLane, turnAlong, bestTotal, chain.last));
    }
    final lead = goalLane.distanceAhead(chain.last.along, goalAlong);
    if (lead == null || lead > 0.001) {
      chain.add(_Node(goalLane, goalAlong, bestTotal, chain.last));
    }
  } else {
    if (chain.last.lane != goalLane ||
        (chain.last.along - goalAlong).abs() > 0.001) {
      chain.add(_Node(goalLane, goalAlong, bestTotal, chain.last));
    }
  }

  final legs = <RouteLeg>[];
  final segs = <_PathSeg>[];
  for (var i = 0; i + 1 < chain.length; i++) {
    final a = chain[i];
    final b = chain[i + 1];
    final pa = a.lane.pointAt(a.along);
    final pb = b.lane.pointAt(b.along);
    final uturn = b.lane.isOppositeOf(a.lane);
    if (!uturn) {
      // Perpendicular turns drive on a.lane up to b's lane coordinate;
      // same-lane steps drive straight to b's along coordinate. In both
      // cases the world segment runs from pa to pb.
      if (b.lane == a.lane) {
        final d = a.lane.distanceAhead(a.along, b.along);
        if (d != null && d > 0.001) {
          legs.add(
            RouteLeg(
              lane: a.lane,
              fromAlong: a.along,
              toAlong: a.along + a.lane.dir * d,
            ),
          );
        }
      } else {
        final turn = b.lane.laneCoord;
        final d = a.lane.distanceAhead(a.along, turn);
        if (d != null && d > 0.001) {
          legs.add(
            RouteLeg(
              lane: a.lane,
              fromAlong: a.along,
              toAlong: a.along + a.lane.dir * d,
            ),
          );
        }
      }
    }
    final len = pa.distanceTo(pb);
    if (uturn) {
      segs.add(
        _PathSeg(
          a: pa,
          b: pb,
          uturn: true,
          startDir: a.lane.directionVector,
          endDir: b.lane.directionVector,
        ),
      );
    } else if (len > 0.001) {
      final dir = (pb - pa) / len;
      segs.add(
        _PathSeg(a: pa, b: pb, uturn: false, startDir: dir, endDir: dir),
      );
    }
  }
  if (segs.isEmpty) return null;

  final path = _buildSmoothPath(segs);
  if (path.length < 2) return null;
  final route = VehicleRoute(
    legs: legs,
    startLane: startLane,
    endLane: goalLane,
    endAlong: goalAlong,
    path: path,
  );
  if (route.distance <= 0.01) return null;
  return route;
}

const double _cornerRadius = 58.0;

List<Vector2> _buildSmoothPath(List<_PathSeg> segs) {
  final trimStart = List<double>.filled(segs.length, 0.0);
  final trimEnd = List<double>.filled(segs.length, 0.0);
  for (var i = 1; i < segs.length; i++) {
    final prev = segs[i - 1];
    final cur = segs[i];
    if (prev.uturn || cur.uturn) continue;
    final lenPrev = prev.a.distanceTo(prev.b);
    final lenCur = cur.a.distanceTo(cur.b);
    if (lenPrev < 0.01 || lenCur < 0.01) continue;
    final dot =
        (prev.endDir.x * cur.startDir.x + prev.endDir.y * cur.startDir.y).clamp(
          -1.0,
          1.0,
        );
    if (dot > 0.9995) continue;
    final r = min(_cornerRadius, min(lenPrev * 0.45, lenCur * 0.45));
    if (r <= 0.5) continue;
    trimEnd[i - 1] = r;
    trimStart[i] = r;
  }

  final out = <Vector2>[];
  void add(Vector2 p) {
    if (out.isEmpty || out.last.distanceTo(p) > 1e-4) {
      out.add(Vector2(p.x, p.y));
    }
  }

  for (var i = 0; i < segs.length; i++) {
    final seg = segs[i];
    if (seg.uturn) {
      add(seg.a);
      _appendUturn(out, seg);
      continue;
    }
    final len = seg.a.distanceTo(seg.b);
    if (len < 1e-3) continue;
    final dir = seg.startDir;
    final start = seg.a + dir * trimStart[i];
    final end = seg.b - dir * trimEnd[i];
    if (i > 0 && trimStart[i] > 0 && trimEnd[i - 1] > 0) {
      final p0 = out.last;
      _appendQuadratic(out, p0, seg.a, start);
      add(end);
    } else {
      add(start);
      add(end);
    }
  }
  return out;
}

void _appendQuadratic(
  List<Vector2> out,
  Vector2 p0,
  Vector2 control,
  Vector2 p2,
) {
  final approx = p0.distanceTo(control) + control.distanceTo(p2);
  final steps = max(4, (approx / 8.0).ceil());
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    final u = 1 - t;
    final x = u * u * p0.x + 2 * u * t * control.x + t * t * p2.x;
    final y = u * u * p0.y + 2 * u * t * control.y + t * t * p2.y;
    final p = Vector2(x, y);
    if (out.isEmpty || out.last.distanceTo(p) > 1e-4) out.add(p);
  }
}

double _forwardSpace(Vector2 p, Vector2 dir, double margin) {
  if (dir.x > 0.5) return kWorldWidth - margin - p.x;
  if (dir.x < -0.5) return p.x - margin;
  if (dir.y > 0.5) return kWorldHeight - margin - p.y;
  return p.y - margin;
}

void _appendUturn(List<Vector2> out, _PathSeg seg) {
  final p0 = seg.a;
  final p3 = seg.b;
  final d = seg.startDir;
  // A cubic curve that leaves the lane ahead and swings back onto the
  // opposite lane. Keep the bulge inside the world edge when close to it.
  final space = max(18.0, _forwardSpace(p0, d, 14.0));
  final bulge = min(110.0, space / 0.75);
  final c1 = p0 + d * bulge;
  final c2 = p3 + d * bulge;
  final approx = p0.distanceTo(p3) + bulge;
  final steps = max(12, (approx / 8.0).ceil());
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    final u = 1 - t;
    final x =
        u * u * u * p0.x +
        3 * u * u * t * c1.x +
        3 * u * t * t * c2.x +
        t * t * t * p3.x;
    final y =
        u * u * u * p0.y +
        3 * u * u * t * c1.y +
        3 * u * t * t * c2.y +
        t * t * t * p3.y;
    final p = Vector2(x, y);
    if (out.isEmpty || out.last.distanceTo(p) > 1e-4) out.add(p);
  }
}

/// Normalises an along-lane coordinate into [0, lane.length).
double normaliseLaneCoord(RoadLane lane, double along) {
  final len = lane.length;
  final m = along % len;
  return m < 0 ? m + len : m;
}
