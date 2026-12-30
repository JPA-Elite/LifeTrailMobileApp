import 'dart:math';
import 'dart:ui' show Rect;

import '../../models/location_dialogue.dart';

const double kWorldWidth = 3900;
const double kWorldHeight = 3000;

// --- Highways -------------------------------------------------------------

/// Five parallel town bands, each split by its own east-west highway.
/// Each highway is 200px wide at its core. The drawn asphalt grows by
/// [kHighwayWiden] on each side into the sidewalk, so the road looks wider
/// in both views while the outer corridor and its centre stay the same.
const double kHighwayHeight = 200;
const double kHighwayWiden = 16;
const double kSidewalkHeight = 46;
const List<double> kHighwayTops = [380, 1000, 1655, 2295];

/// Bottom edge of the highway starting at [top].
double highwayBottom(double top) => top + kHighwayHeight;

/// True when the vertical span [top, bottom] touches any highway asphalt.
bool overlapsHighway(double top, double bottom) =>
    kHighwayTops.any((t) => top < t + kHighwayHeight && bottom > t);

/// True when [y] sits on highway asphalt itself (not sidewalks/grass).
/// Lamps use this: sidewalk edge is fine, middle of the road is not.
bool isOnAsphalt(double y) =>
    kHighwayTops.any((t) => y >= t && y <= t + kHighwayHeight);

/// True when the point is on any road asphalt: horizontal highways or
/// either vertical street. This is what must stay clear so props never
/// sit centered on a junction and block the way.
bool isOnAnyAsphalt(double x, double y) =>
    isOnAsphalt(y) || isOnVerticalStreet(x);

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
  const LocationModel(
    id: 'home',
    name: 'Home',
    x: 1340,
    y: 1315,
    w: 440,
    h: 280,
    color: 0xFFE6B8AF,
    doorOffset: 32,
  ),
  const LocationModel(
    id: 'plaza',
    name: 'Plaza',
    x: 2120,
    y: 1260,
    w: 460,
    h: 335,
    color: 0xFF93C47D,
    doorSide: 'top',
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
    y: 1915,
    w: 460,
    h: 270,
    color: 0xFFB7C9E2,
  ),
  const LocationModel(
    id: 'mall',
    name: 'Mall',
    x: 3020,
    y: 1915,
    w: 560,
    h: 270,
    color: 0xFFD5A6BD,
  ),
  const LocationModel(
    id: 'police',
    name: 'Police Station',
    x: 2120,
    y: 1915,
    w: 460,
    h: 270,
    color: 0xFF4A86E8,
  ),
  // --- Band 5: southern row (doors face north) ---
  const LocationModel(
    id: 'computer',
    name: 'Computer Center',
    x: 60,
    y: 2555,
    w: 440,
    h: 300,
    color: 0xFF8E7CC3,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'amusement',
    name: 'Amusement Park',
    x: 800,
    y: 2555,
    w: 560,
    h: 300,
    color: 0xFFFFD966,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'beach',
    name: 'Beach',
    x: 1400,
    y: 2555,
    w: 480,
    h: 300,
    color: 0xFF4DD0E1,
    doorSide: 'top',
  ),
  const LocationModel(
    id: 'fishing',
    name: 'Fishing Area',
    x: 2020,
    y: 2555,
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
    y: 2555,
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
