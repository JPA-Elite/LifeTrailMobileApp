import 'dart:math';
import 'dart:ui' show Offset, Rect;

import '../../models/location_dialogue.dart';

const double kWorldWidth = 3900;

/// Extra space inserted at the centre of the old town so the new circular
/// park and ring highway fit between the second and third highways. The row
/// below that point moves down by this amount and the world gets taller.
const double kCenterSpaceShift = 1142;
const double kWorldHeight = 3000 + kCenterSpaceShift;

// --- Centre circular space -------------------------------------------------

/// Landmark fountain plaza at the exact heart of the town map. The circular
/// fountain with the LIFETRAIL billboard sits in the middle of a round park
/// and a circular ring highway, while the old grid of highways stays around
/// it.
const double kFountainX = kWorldWidth / 2;
const double kFountainY = kWorldHeight / 2;

/// Rider destination id and map tag for the billboard fountain landmark.
const String kBillboardFountainId = 'billboard_fountain';
const String kBillboardFountainName = 'Billboard Fountain';

/// Radius of the circular paved plaza around the fountain.
const double kFountainPlazaRadius = 160;

/// Outer radius of the stone basin wall and the water inside it.
const double kFountainBasinRadius = 106;
const double kFountainWaterRadius = 96;

/// Billboard screen on its single stand, above the fountain water.
const double kFountainBillboardWidth = 160;
const double kFountainBillboardBottom = 104;
const double kFountainBillboardTop = 192;

/// Distance from the town centre to the vehicle stop point on the south park
/// drive. The vehicle parks there with its nose inside the fountain plaza.
const double kFountainStopOffset = kFountainBasinRadius + 104;

/// Distance from the town centre to the rider drop-off point inside the
/// fountain plaza, clear of the basin wall on every side.
const double kFountainExitOffset = kFountainBasinRadius + 30;

/// True when (x, y) is within [margin] of the fountain plaza paving.
bool inFountainPlaza(double x, double y, {double margin = 0}) {
  final dx = x - kFountainX;
  final dy = y - kFountainY;
  final r = kFountainPlazaRadius + margin;
  return dx * dx + dy * dy <= r * r;
}

/// Collision rectangles that approximate the round fountain basin. Stacked
/// horizontal slices keep feet outside the water on every side while the
/// circular paving, flower beds and benches stay walkable.
List<Rect> centerFountainSolidRects() {
  const slices = 5;
  final out = <Rect>[];
  const r = kFountainBasinRadius;
  const sliceH = 2 * kFountainBasinRadius / slices;
  for (var i = 0; i < slices; i++) {
    final y0 = -r + i * sliceH;
    final y1 = y0 + sliceH;
    // Use the edge nearest the centre so the box never leaves a gap.
    final nearEdge = (y0 <= 0 && y1 >= 0)
        ? 0.0
        : (y0.abs() < y1.abs() ? y0.abs() : y1.abs());
    final half = sqrt(r * r - nearEdge * nearEdge);
    out.add(
      Rect.fromLTRB(
        kFountainX - half,
        kFountainY + y0 - 2,
        kFountainX + half,
        kFountainY + y1 + 2,
      ),
    );
  }
  return out;
}

// --- Central circular highway ring -----------------------------------------

/// The new space at the centre, from the fountain outward:
///   fountain plaza   0 .. 160
///   central park     0 .. [kParkRadius] (352)
///   inner sidewalk   352 .. [kRingInnerRadius] (380)
///   ring asphalt     380 .. [kRingOuterRadius] (608)
///   outer sidewalk   608 .. [kRingOuterSidewalkRadius] (636)
const double kRingSidewalk = 28;
const double kRingInnerRadius = 380;
const double kRingOuterRadius = 608;
const double kParkRadius = kRingInnerRadius - kRingSidewalk;
const double kRingOuterSidewalkRadius = kRingOuterRadius + kRingSidewalk;

/// Centre line of the two-lane ring highway.
const double kRingCenterRadius = (kRingInnerRadius + kRingOuterRadius) / 2;

/// Two wide lanes, 114 units each, so the ring road reads as a spacious
/// highway like the main town roads.
const int kRingLaneCount = 2;
const double kRingLaneWidth =
    (kRingOuterRadius - kRingInnerRadius) / kRingLaneCount;

/// Lane centre radii (inner lane and outer lane).
const double kRingLaneInnerRadius = kRingInnerRadius + kRingLaneWidth / 2;
const double kRingLaneOuterRadius = kRingOuterRadius - kRingLaneWidth / 2;
const List<double> kRingLaneRadii = [
  kRingLaneInnerRadius,
  kRingLaneOuterRadius,
];
const double kRingCircumference = 2 * pi * kRingCenterRadius;

/// Footpaths inside the central park.
const double kParkWalkInnerRadius = 210;
const double kParkWalkOuterRadius = 320;
const double kParkPathHalfWidth = 17.0;

/// Distance from the centre of the town to (x, y).
double centerDistance(double x, double y) {
  final dx = x - kFountainX;
  final dy = y - kFountainY;
  return sqrt(dx * dx + dy * dy);
}

/// Angle of (x, y) around the fountain, in radians.
double ringAngleAt(double x, double y) => atan2(y - kFountainY, x - kFountainX);

/// Normalises an along-ring coordinate into [0, [kRingCircumference]).
double normaliseRingAlong(double along) {
  final m = along % kRingCircumference;
  return m < 0 ? m + kRingCircumference : m;
}

/// Ring angle (radians) for an along-ring coordinate.
double ringAngleForAlong(double along) {
  const full = 2 * pi;
  final a = (along / kRingCenterRadius) % full;
  return a < 0 ? a + full : a;
}

/// Along-ring coordinate for a ring [angle] in radians.
double ringAlongForAngle(double angle) {
  const full = 2 * pi;
  var a = angle % full;
  if (a < 0) a += full;
  return a * kRingCenterRadius;
}

/// Along-ring coordinate of the point (x, y).
double ringAlongAt(double x, double y) => ringAlongForAngle(ringAngleAt(x, y));

/// World point at [radius] from the centre and [along] around the ring.
Offset ringPointAt(double radius, double along) {
  final a = ringAngleForAlong(along);
  return Offset(kFountainX + cos(a) * radius, kFountainY + sin(a) * radius);
}

/// Point on the ring highway at [along] for traffic lane [lane].
Offset ringLanePoint(int lane, double along) =>
    ringPointAt(kRingLaneRadii[lane], along);

/// Unit tangent (direction of travel) of the clockwise ring at [along].
Offset ringTangentAt(double along) {
  final a = ringAngleForAlong(along);
  return Offset(-sin(a), cos(a));
}

/// Distance forward (clockwise) along the ring from [from] to [to].
double ringForwardDistance(double from, double to) =>
    normaliseRingAlong(to - from);

/// True when (x, y) is in the new central circular space (park, ring
/// highway and its sidewalks), with an optional [margin].
bool inCentralSpace(double x, double y, {double margin = 0}) =>
    centerDistance(x, y) <= kRingOuterSidewalkRadius + margin;

/// True when (x, y) sits on the circular ring highway's asphalt.
bool isOnRingAsphalt(double x, double y, {double margin = 0}) {
  final r = centerDistance(x, y);
  return r >= kRingInnerRadius - margin && r <= kRingOuterRadius + margin;
}

// --- Ring connector roads --------------------------------------------------

/// Straight roads that join the ring highway to the town grid, so the ring
/// is part of the road network: two links to the east-west highways, one
/// east link to the cross street and one west side road to the west street.
/// Each link is as wide as the ring's two lanes, with a footpath either
/// side like the other streets.
const double kRingConnectorHalfWidth =
    (kRingOuterRadius - kRingInnerRadius) / 2;
const double kRingConnectorSidewalk = 24;

/// Centre line of the west side road that joins the ring to the west street
/// below the Home and Plaza lots, so neither doorway is blocked.
const double kRingWestLinkY = 2368;

/// Asphalt rectangles of the connector roads. Each starts inside the road
/// it connects to and ends inside the ring asphalt, so the two surfaces
/// merge at the junction.
List<Rect> buildRingConnectorRoads() {
  const hw = kRingConnectorHalfWidth;
  final westDy = kRingWestLinkY - kFountainY;
  final westEndX =
      kFountainX -
      sqrt(kRingCenterRadius * kRingCenterRadius - westDy * westDy);
  return [
    // North link: ring to the second east-west highway.
    Rect.fromLTRB(
      kFountainX - hw,
      kHighwayTops[1] + kHighwayHeight * 0.75,
      kFountainX + hw,
      kFountainY - kRingCenterRadius,
    ),
    // South link: ring to the third east-west highway.
    Rect.fromLTRB(
      kFountainX - hw,
      kFountainY + kRingCenterRadius,
      kFountainX + hw,
      kHighwayTops[2] + kHighwayHeight * 0.5,
    ),
    // East link: ring to the north-south cross street.
    Rect.fromLTRB(
      kFountainX + kRingCenterRadius,
      kFountainY - hw,
      kCrossStreetLeft + kCrossStreetWidth / 2,
      kFountainY + hw,
    ),
    // West link: ring to the west street, below the Home and Plaza lots.
    Rect.fromLTRB(
      kWestStreetLeft + kCrossStreetWidth,
      kRingWestLinkY - hw,
      westEndX,
      kRingWestLinkY + hw,
    ),
  ];
}

/// True when (x, y) sits on the asphalt of a ring connector road.
bool isOnRingConnector(double x, double y, {double margin = 0}) =>
    buildRingConnectorRoads().any(
      (r) => r.inflate(margin).contains(Offset(x, y)),
    );

/// Paved footpaths beside each connector road. Every strip stops at the
/// outer ring sidewalk, so a footpath never paints over the ring asphalt.
List<TownStrip> buildRingConnectorSidewalks() {
  const pad = kRingConnectorSidewalk;
  const color = 0xFFC9C4B8;
  // Distance from the ring centre to the outer edge of the outer ring
  // sidewalk, measured [offset] away from the ring's centre line.
  double reach(double offset) => sqrt(
    kRingOuterSidewalkRadius * kRingOuterSidewalkRadius - offset * offset,
  );

  final roads = buildRingConnectorRoads();
  final north = roads[0];
  final east = roads[2];
  final west = roads[3];
  final out = <TownStrip>[];

  // North and south links run along the fountain's own centre line, so the
  // same reach applies to all four of their footpath strips.
  final along = reach(kRingConnectorHalfWidth + pad);
  final northStart = kHighwayTops[1] + kHighwayHeight + kHighwayWiden;
  final northEnd = kFountainY - along;
  final southStart = kFountainY + along;
  final southEnd = kHighwayTops[2] - kSidewalkHeight;
  for (final x in [north.left - pad, north.right]) {
    out.add(
      TownStrip(
        x: x,
        y: northStart,
        w: pad,
        h: northEnd - northStart,
        color: color,
      ),
    );
    out.add(
      TownStrip(
        x: x,
        y: southStart,
        w: pad,
        h: southEnd - southStart,
        color: color,
      ),
    );
  }

  // East link footpaths, from the ring up to the cross street's pavement.
  final eastStart = kFountainX + along;
  final eastEnd = kCrossStreetLeft - kVerticalSidewalkWidth;
  for (final y in [east.top - pad, east.bottom]) {
    out.add(
      TownStrip(
        x: eastStart,
        y: y,
        w: eastEnd - eastStart,
        h: pad,
        color: color,
      ),
    );
  }

  // West link footpaths, from the west street's pavement to the ring. The
  // strips sit off the ring's horizontal centre line, so each one uses the
  // reach of its own farthest row.
  final westStart =
      kWestStreetLeft + kCrossStreetWidth + kVerticalSidewalkWidth;
  final westTopEnd = kFountainX - reach((west.top - kFountainY).abs());
  final westBottomEnd =
      kFountainX - reach((west.bottom + pad - kFountainY).abs());
  out.add(
    TownStrip(
      x: westStart,
      y: west.top - pad,
      w: westTopEnd - westStart,
      h: pad,
      color: color,
    ),
  );
  out.add(
    TownStrip(
      x: westStart,
      y: west.bottom,
      w: westBottomEnd - westStart,
      h: pad,
      color: color,
    ),
  );
  return out;
}

// --- Highways -------------------------------------------------------------

/// Five parallel town bands, each split by its own east-west highway.
/// Each highway is 200px wide at its core. The drawn asphalt grows by
/// [kHighwayWiden] on each side into the sidewalk, so the road looks wider
/// in both views while the outer corridor and its centre stay the same.
/// The two southern highways move down with [kCenterSpaceShift] to make
/// room for the new circular central space.
const double kHighwayHeight = 200;
const double kHighwayWiden = 16;
const double kSidewalkHeight = 46;
const List<double> kHighwayTops = [
  380,
  1000,
  1655 + kCenterSpaceShift,
  2295 + kCenterSpaceShift,
];

/// Bottom edge of the highway starting at [top].
double highwayBottom(double top) => top + kHighwayHeight;

/// True when the vertical span [top, bottom] touches any highway asphalt.
bool overlapsHighway(double top, double bottom) =>
    kHighwayTops.any((t) => top < t + kHighwayHeight && bottom > t);

/// True when [y] sits on highway asphalt itself (not sidewalks/grass).
/// Lamps use this: sidewalk edge is fine, middle of the road is not.
bool isOnAsphalt(double y) =>
    kHighwayTops.any((t) => y >= t && y <= t + kHighwayHeight);

/// True when the point is on any road asphalt: horizontal highways, either
/// vertical street, the ring highway or a connector road. This is what must
/// stay clear so props never sit centered on a junction and block the way.
bool isOnAnyAsphalt(double x, double y) =>
    isOnAsphalt(y) ||
    isOnVerticalStreet(x) ||
    isOnRingAsphalt(x, y) ||
    isOnRingConnector(x, y);

/// True when [y] is on highway asphalt or its sidewalks (with a small
/// safety margin so tall props like lamp glows / tree canopies never
/// visually bleed onto the road either).
bool decorationOnRoad(double y, {double margin = 24}) => kHighwayTops.any(
  (t) =>
      y > t - kSidewalkHeight - margin &&
      y < t + kHighwayHeight + kSidewalkHeight + margin,
);

/// North-south street crossing every highway.
const double kCrossStreetLeft = 2780;
const double kCrossStreetWidth = 200;
const double kCrossStreetRight = kCrossStreetLeft + kCrossStreetWidth;

/// A second north-south street on the west side of town, running beside
/// the west column of lots.
const double kWestStreetLeft = 560;

/// Pavement strips flanking every north-south street.
const double kVerticalSidewalkWidth = 30;

/// Left edges of every north-south street, west to east.
const List<double> kVerticalStreetLefts = [kWestStreetLeft, kCrossStreetLeft];

/// True when [x] sits on one of the north-south streets' asphalt.
bool isOnVerticalStreet(double x, {double margin = 0}) => kVerticalStreetLefts
    .any((l) => x >= l - margin && x <= l + kCrossStreetWidth + margin);

// --- Traffic lanes ----------------------------------------------------------

/// Each highway carries two lanes: eastbound (+1) on the north half,
/// westbound (-1) on the south half.
double laneCenterY(double highwayTop, int dir) => dir > 0
    ? highwayTop + kHighwayHeight * 0.25
    : highwayTop + kHighwayHeight * 0.75;

/// X of the stop line a [dir] vehicle must halt behind at the junction.
double stopLineX(int dir) =>
    dir > 0 ? kCrossStreetLeft - 46 : kCrossStreetRight + 46;

/// X of the lane centre for a north-south street travelling in [dir]
/// (+1 southbound, -1 northbound).
double crossLaneCenterX(double streetLeft, int dir) =>
    dir > 0 ? streetLeft + 150 : streetLeft + 50;

// --- Streets --------------------------------------------------------------

class TownStrip {
  final double x;
  final double y;
  final double w;
  final double h;
  final int color;

  const TownStrip({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.color,
  });
}

/// Asphalt + sidewalks, drawn under everything else. The vertical streets
/// are drawn first so every highway stays continuous over the junctions.
List<TownStrip> buildTownRoads() => [
  // Pavement flanking both north-south streets.
  for (final left in kVerticalStreetLefts) ...[
    TownStrip(
      x: left - kVerticalSidewalkWidth,
      y: 0,
      w: kVerticalSidewalkWidth,
      h: kWorldHeight,
      color: 0xFFC9C4B8,
    ),
    TownStrip(
      x: left + kCrossStreetWidth,
      y: 0,
      w: kVerticalSidewalkWidth,
      h: kWorldHeight,
      color: 0xFFC9C4B8,
    ),
  ],
  for (final left in kVerticalStreetLefts)
    TownStrip(
      x: left,
      y: 0,
      w: kCrossStreetWidth,
      h: kWorldHeight,
      color: 0xFF555555,
    ),
  for (final top in kHighwayTops) ...[
    TownStrip(
      x: 0,
      y: top - kHighwayWiden,
      w: kWorldWidth,
      h: kHighwayHeight + kHighwayWiden * 2,
      color: 0xFF4A4A4A,
    ),
    TownStrip(
      x: 0,
      y: top - kSidewalkHeight,
      w: kWorldWidth,
      h: kSidewalkHeight - kHighwayWiden,
      color: 0xFFC9C4B8,
    ),
    TownStrip(
      x: 0,
      y: top + kHighwayHeight + kHighwayWiden,
      w: kWorldWidth,
      h: kSidewalkHeight - kHighwayWiden,
      color: 0xFFC9C4B8,
    ),
  ],
];

// --- Buildings ------------------------------------------------------------

/// Buildings sit clear of the roads: north-side ones face south, south-side
/// ones face north, and every door opens onto a street or sidewalk.
List<LocationModel> buildTownLocations() => [
  // --- Band 1: northern shops (doors face south) ---
  const LocationModel(
    id: 'repair',
    name: 'Repair Shop',
    x: 60,
    y: 40,
    w: 440,
    h: 280,
    color: 0xFF8E9E9E,
  ),
  const LocationModel(
    id: 'bookstore',
    name: 'Book Store',
    x: 1050,
    y: 40,
    w: 440,
    h: 280,
    color: 0xFFB45F06,
  ),
  const LocationModel(
    id: 'supermarket',
    name: 'Super Market',
    x: 1900,
    y: 40,
    w: 560,
    h: 280,
    color: 0xFF6AA84F,
  ),
  const LocationModel(
    id: 'pizzahut',
    name: 'Pizza Hut',
    x: 3020,
    y: 40,
    w: 480,
    h: 280,
    color: 0xFFE06666,
  ),
  // --- Band 2: hospital row (doors face south) ---
  const LocationModel(
    id: 'hospital',
    name: 'Hospital',
    x: 60,
    y: 640,
    w: 440,
    h: 280,
    color: 0xFFF1F1F1,
  ),
  const LocationModel(
    id: 'restaurant',
    name: 'Restaurant',
    x: 60,
    y: 1260,
    w: 440,
    h: 260,
    color: 0xFFE69138,
  ),
  const LocationModel(
    id: 'laundry',
    name: 'Laundry Shop',
    x: 60,
    y: 1915,
    w: 440,
    h: 280,
    color: 0xFF6FA8DC,
  ),
  // --- Band 3: home row (doors face south) ---
  const LocationModel(
    id: 'school',
    name: 'School',
    x: 2080,
    y: 640,
    w: 440,
    h: 280,
    color: 0xFF6FA8DC,
  ),
  const LocationModel(
    id: 'church',
    name: 'Church',
    x: 920,
    y: 640,
    w: 380,
    h: 260,
    color: 0xFFD9D2E9,
  ),
  const LocationModel(
    id: 'park',
    name: 'Park',
    x: 3100,
    y: 640,
    w: 420,
    h: 300,
    color: 0xFF6AA84F,
  ),
  // --- Band 4: bank row (doors face south) ---
  // Home and the Plaza stay beside the west street, just outside the new
  // central circular space, with their doors facing that street.
  const LocationModel(
    id: 'home',
    name: 'Home',
    x: 850,
    y: 1500,
    w: 440,
    h: 280,
    color: 0xFFE6B8AF,
    doorSide: 'left',
    doorOffset: 32,
  ),
  const LocationModel(
    id: 'plaza',
    name: 'Plaza',
    x: 850,
    y: 1850,
    w: 460,
    h: 335,
    color: 0xFF93C47D,
    doorSide: 'left',
  ),
  const LocationModel(
    id: 'workplace',
    name: 'Café',
    x: 3220,
    y: 1260,
    w: 600,
    h: 335,
    color: 0xFFFFD966,
    doorOffset: 50,
  ),
  // --- Band 4: bank row (doors face south), police included ---
  const LocationModel(
    id: 'bank',
    name: 'Bank',
    x: 800,
    y: 1915 + kCenterSpaceShift,
    w: 460,
    h: 270,
    color: 0xFFB7C9E2,
  ),
  const LocationModel(
    id: 'mall',
    name: 'Mall',
    x: 3020,
    y: 1915 + kCenterSpaceShift,
    w: 560,
    h: 270,
    color: 0xFFD5A6BD,
  ),
  const LocationModel(
    id: 'police',
    name: 'Police Station',
    x: 2120,
    y: 1915 + kCenterSpaceShift,
    w: 460,
    h: 270,
    color: 0xFF4A86E8,
  ),
  // --- Band 5: southern row (doors face north) ---
  const LocationModel(
    id: 'computer',
    name: 'Computer Center',
    x: 60,
    y: 2555 + kCenterSpaceShift,
    w: 440,
    h: 300,
    color: 0xFF8E7CC3,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'amusement',
    name: 'Amusement Park',
    x: 800,
    y: 2555 + kCenterSpaceShift,
    w: 560,
    h: 300,
    color: 0xFFFFD966,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'beach',
    name: 'Beach',
    x: 1400,
    y: 2555 + kCenterSpaceShift,
    w: 480,
    h: 300,
    color: 0xFF4DD0E1,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'fishing',
    name: 'Fishing Area',
    x: 2020,
    y: 2555 + kCenterSpaceShift,
    w: 480,
    h: 300,
    color: 0xFF6D9EEB,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'hotel',
    name: 'Hotel',
    // Shifted a little east of the mall row so its west-side gate has room
    // to open onto the north-south highway without blocking the pavement.
    x: 3060,
    y: 2555 + kCenterSpaceShift,
    w: 560,
    h: 300,
    color: 0xFFB39DDB,
    // The hotel entrance faces the north-south highway on the west side.
    doorSide: 'left',
  ),
];

// --- Street dressing ------------------------------------------------------

class TownDecoration {
  final String kind;
  final double x;
  final double y;
  final double size;

  const TownDecoration(this.kind, this.x, this.y, this.size);

  /// Trees, benches, lamps and hydrants are physical obstacles; bushes and
  /// flower beds are purely decorative.
  bool get solid => kind != 'bush' && kind != 'flowers';
}

/// Spaced along every highway's shoulders: street trees, benches, lamps
/// and hedges. Decoration x/y is the point where it meets the ground, and
/// anything too close to a doorway is skipped so entrances stay walkable.
List<TownDecoration> buildTownDecorations() {
  final out = <TownDecoration>[];
  final doors = buildTownLocations().map((l) => l.doorX).toList();

  bool clearOfDoors(double x, {double margin = 170}) =>
      doors.every((dx) => (dx - x).abs() > margin);

  for (final top in kHighwayTops) {
    final bottom = top + kHighwayHeight;
    // Street trees on the verges either side of the highway.
    for (var x = 240.0; x < kWorldWidth - 140; x += 280) {
      if (isOnVerticalStreet(x, margin: 140) ||
          isOnVerticalStreet(x + 150, margin: 140)) {
        continue;
      }
      if (clearOfDoors(x)) {
        out.add(TownDecoration('tree', x, top - kSidewalkHeight - 12, 132));
        out.add(
          TownDecoration('tree', x + 150, bottom + kSidewalkHeight + 12, 132),
        );
      }
    }

    // Benches and lamps along the sidewalks, clear of the doorways so no
    // entrance is blocked.
    for (var x = 420.0; x < kWorldWidth - 220; x += 420) {
      if (!isOnVerticalStreet(x, margin: 180) && clearOfDoors(x, margin: 130)) {
        out.add(TownDecoration('bench', x, top - kSidewalkHeight + 24, 84));
      }
      if (!isOnVerticalStreet(x + 210, margin: 180) &&
          clearOfDoors(x + 210, margin: 130)) {
        out.add(TownDecoration('bench', x + 210, bottom + 26, 84));
      }
    }
    for (var x = 300.0; x < kWorldWidth - 100; x += 340) {
      // Lamps line the highway on the grass just outside the sidewalk:
      // visible from the road, never centered on asphalt, never blocking
      // the sidewalk way. Vertical-street junctions are always skipped.
      if (isOnVerticalStreet(x, margin: 180)) continue;
      final northX = x;
      final southX = x + 170;
      if (isOnVerticalStreet(southX, margin: 180)) continue;
      final northY = top - kSidewalkHeight - 14;
      final southY = bottom + kSidewalkHeight + 14;
      if (clearOfDoors(northX, margin: 100) &&
          !isOnAnyAsphalt(northX, northY)) {
        out.add(TownDecoration('lamp', northX, northY, 60));
      }
      if (clearOfDoors(southX, margin: 100) &&
          !isOnAnyAsphalt(southX, southY)) {
        out.add(TownDecoration('lamp', southX, southY, 60));
      }
    }

    // Hedges and flower beds in the grass, clear of the doorways.
    // Explicitly skipped on the road corridor and the crossing street
    // so the 5-dot flower beds never sit centered on a junction.
    for (var x = 160.0; x < kWorldWidth - 260; x += 360) {
      if (isOnVerticalStreet(x, margin: 200)) continue;
      final flowerX = x + 180;
      if (isOnVerticalStreet(flowerX, margin: 200)) continue;
      if (clearOfDoors(x, margin: 210)) {
        final bushY = top - kSidewalkHeight - 60;
        final flowerY = bottom + kSidewalkHeight + 96;
        if (!decorationOnRoad(bushY) && !isOnAnyAsphalt(x, bushY)) {
          out.add(TownDecoration('bush', x, bushY, 96));
        }
        if (!decorationOnRoad(flowerY) && !isOnAnyAsphalt(flowerX, flowerY)) {
          out.add(TownDecoration('flowers', flowerX, flowerY, 70));
        }
      }
    }
  }
  out.add(const TownDecoration('hydrant', 920, 1266, 44));
  out.add(const TownDecoration('hydrant', 3300, 1619, 44));

  // A few trash bins along the sidewalks. Deterministic so every run matches,
  // sparse so they stay eye-catching rather than crowded. Each one is a
  // working bin the player can use to throw garbage away.
  final binRnd = Random(97);
  var placedBins = 0;
  for (var attempt = 0; attempt < 90 && placedBins < 7; attempt++) {
    final top = kHighwayTops[binRnd.nextInt(kHighwayTops.length)];
    final north = binRnd.nextBool();
    final x = 220 + binRnd.nextDouble() * (kWorldWidth - 440);
    final y = north ? top - kSidewalkHeight + 26 : top + kHighwayHeight + 28;
    if (isOnVerticalStreet(x, margin: 170)) continue;
    if (!clearOfDoors(x, margin: 160)) continue;
    final tooClose = out.any(
      (d) => d.solid && (d.x - x).abs() < 125 && (d.y - y).abs() < 110,
    );
    if (tooClose) continue;
    out.add(TownDecoration('trashbin', x, y, 64));
    placedBins++;
  }

  // The new central circular space and its connector roads stay clear:
  // nothing from the old highway shoulders may sit on the park, the ring
  // highway or the roads that link it to the town grid.
  out.removeWhere(
    (d) =>
        inCentralSpace(d.x, d.y, margin: 40) ||
        isOnRingConnector(d.x, d.y, margin: 60),
  );

  return out;
}

/// Where the wanderers of the town are allowed to roam: the sidewalks of
/// every highway plus both vertical streets' pavement between them.
List<Rect> buildPedestrianBands() {
  // Vertical pavement runs between the highway corridors.
  final verticalBands = <({double top, double bottom})>[];
  var bandTop = 60.0;
  for (final top in kHighwayTops) {
    verticalBands.add((top: bandTop, bottom: top - 30));
    bandTop = top + kHighwayHeight + 50;
  }
  verticalBands.add((top: bandTop, bottom: kWorldHeight - 60));

  return [
    for (final top in kHighwayTops) ...[
      Rect.fromLTRB(140, top - 42, 3760, top - 4),
      Rect.fromLTRB(
        140,
        top + kHighwayHeight + 4,
        3760,
        top + kHighwayHeight + 42,
      ),
    ],
    for (final left in kVerticalStreetLefts) ...[
      for (final band in verticalBands) ...[
        Rect.fromLTRB(
          left - kVerticalSidewalkWidth + 4,
          band.top,
          left - 4,
          band.bottom,
        ),
        Rect.fromLTRB(
          left + kCrossStreetWidth + 4,
          band.top,
          left + kCrossStreetWidth + kVerticalSidewalkWidth - 4,
          band.bottom,
        ),
      ],
    ],
  ];
}
