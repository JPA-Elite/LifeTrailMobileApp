part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Architecture: building styles, detailed facades, roofs and open lots
// ---------------------------------------------------------------------------

const Set<String> _openLotIds = {
  'park',
  'plaza',
  'beach',
  'fishing',
  'amusement',
};

bool _isOpenLot(String id) => _openLotIds.contains(id);

/// Footprint of the church's 3D front tower. Its front face stands
/// [churchTowerDepth] units in front of the church wall.
const double churchTowerHalfWidth = 46.0;
const double churchTowerDepth = 24.0;

enum _RoofStyle { gableX, hip, flat }

class _BuildingSpec {
  const _BuildingSpec({
    required this.wall,
    required this.trim,
    required this.roof,
    this.finish = _WallFinish.brick,
    this.roofStyle = _RoofStyle.gableX,
    this.height = 178,
    this.roofRise = 46,
    this.floors = 2,
    this.storefront = false,
    this.awnings = false,
    this.awningA = const Color(0xFFB0392F),
    this.awningB = const Color(0xFFF6EFE2),
    this.shutters = false,
    this.shutterColor,
    this.chimney = false,
    this.porch = false,
    this.tower = false,
    this.pediment = false,
    this.porticoWidth = 0,
    this.columns = 0,
    this.emblem,
    this.fascia,
    this.stainedGlass = false,
    this.doorColor,
    this.glassAtrium = false,
    this.roofUnits = false,
    this.signZ,
    this.signH = 26,
    this.groundWindowZ = 28,
    this.groundWindowH = 48,
    this.tallWindows = false,
  });

  final Color wall;
  final Color trim;
  final Color roof;
  final _WallFinish finish;
  final _RoofStyle roofStyle;
  final double height;
  final double roofRise;
  final int floors;
  final bool storefront;
  final bool awnings;
  final Color awningA;
  final Color awningB;
  final bool shutters;
  final Color? shutterColor;
  final bool chimney;
  final bool porch;
  final bool tower;
  final bool pediment;
  final double porticoWidth;
  final int columns;
  final String? emblem;
  final Color? fascia;
  final bool stainedGlass;
  final Color? doorColor;
  final bool glassAtrium;
  final bool roofUnits;
  final double? signZ;
  final double signH;
  final double groundWindowZ;
  final double groundWindowH;
  final bool tallWindows;
}

_BuildingSpec _specFor(String id, Color base) {
  switch (id) {
    case 'home':
      return const _BuildingSpec(
        wall: Color(0xFFE8D8BE),
        trim: Color(0xFFFFFAF1),
        roof: Color(0xFF3D4757),
        finish: _WallFinish.siding,
        roofRise: 54,
        height: 164,
        floors: 1,
        shutters: true,
        shutterColor: Color(0xFF4C6650),
        chimney: true,
        porch: true,
        doorColor: Color(0xFF6C4427),
        signZ: 83,
        signH: 17,
        groundWindowZ: 28,
        groundWindowH: 48,
      );
    case 'repair':
      return const _BuildingSpec(
        wall: Color(0xFF95A2A2),
        trim: Color(0xFFDDE4E3),
        roof: Color(0xFF3C444C),
        finish: _WallFinish.corrugated,
        roofStyle: _RoofStyle.flat,
        height: 174,
        floors: 1,
        storefront: true,
        doorColor: Color(0xFF3B4A55),
        fascia: Color(0xFF2E4959),
        roofUnits: true,
        signZ: 88,
        signH: 26,
      );
    case 'bookstore':
      return const _BuildingSpec(
        wall: Color(0xFF9C6C49),
        trim: Color(0xFFF0E0C4),
        roof: Color(0xFF453734),
        finish: _WallFinish.brick,
        roofRise: 44,
        height: 178,
        floors: 2,
        storefront: true,
        awnings: true,
        awningA: Color(0xFF3E6B4F),
        awningB: Color(0xFFF1E6C8),
        doorColor: Color(0xFF5A3521),
      );
    case 'supermarket':
      return const _BuildingSpec(
        wall: Color(0xFFE4E9DB),
        trim: Color(0xFFF7F9F0),
        roof: Color(0xFF6A7278),
        finish: _WallFinish.panels,
        roofStyle: _RoofStyle.flat,
        height: 176,
        floors: 1,
        storefront: true,
        fascia: Color(0xFF3E8448),
        doorColor: Color(0xFF2F5A38),
        roofUnits: true,
        signZ: 88,
        signH: 26,
      );
    case 'pizzahut':
      return const _BuildingSpec(
        wall: Color(0xFFF1E4C9),
        trim: Color(0xFFFBF5E8),
        roof: Color(0xFFB03A2E),
        finish: _WallFinish.brick,
        roofStyle: _RoofStyle.hip,
        roofRise: 48,
        height: 168,
        floors: 1,
        storefront: true,
        awnings: true,
        awningA: Color(0xFFB7372C),
        awningB: Color(0xFFF7EFE0),
        doorColor: Color(0xFF6A3423),
      );
    case 'hospital':
      return const _BuildingSpec(
        wall: Color(0xFFF2F4F2),
        trim: Color(0xFFDCE7EC),
        roof: Color(0xFF7C8892),
        finish: _WallFinish.panels,
        roofStyle: _RoofStyle.flat,
        height: 190,
        floors: 2,
        storefront: true,
        fascia: Color(0xFF4F87A8),
        emblem: 'cross',
        doorColor: Color(0xFF3D6F88),
        roofUnits: true,
        signZ: 88,
        signH: 26,
      );
    case 'restaurant':
      return const _BuildingSpec(
        wall: Color(0xFFE9A65F),
        trim: Color(0xFFFFF3DC),
        roof: Color(0xFF6B4033),
        finish: _WallFinish.siding,
        roofRise: 46,
        height: 172,
        floors: 1,
        storefront: true,
        awnings: true,
        awningA: Color(0xFF9F2F2A),
        awningB: Color(0xFFF4E6C9),
        doorColor: Color(0xFF5C3624),
        chimney: true,
      );
    case 'laundry':
      return const _BuildingSpec(
        wall: Color(0xFFA2C8E2),
        trim: Color(0xFFFFFFFF),
        roof: Color(0xFF4B5B6A),
        finish: _WallFinish.tile,
        roofStyle: _RoofStyle.flat,
        height: 170,
        floors: 1,
        storefront: true,
        awnings: true,
        awningA: Color(0xFF2D6BA3),
        awningB: Color(0xFFF3F8FC),
        doorColor: Color(0xFF315A7E),
      );
    case 'school':
      return const _BuildingSpec(
        wall: Color(0xFFB55B45),
        trim: Color(0xFFEFE3CD),
        roof: Color(0xFF4E5862),
        finish: _WallFinish.brick,
        roofStyle: _RoofStyle.flat,
        height: 198,
        floors: 2,
        pediment: true,
        porticoWidth: 272,
        columns: 2,
        emblem: 'clock',
        doorColor: Color(0xFF5A3723),
        signH: 22,
      );
    case 'church':
      return const _BuildingSpec(
        wall: Color(0xFFE4DDD0),
        trim: Color(0xFFB5A78E),
        roof: Color(0xFF484E5A),
        finish: _WallFinish.stone,
        roofRise: 60,
        height: 178,
        floors: 1,
        tower: true,
        stainedGlass: true,
        doorColor: Color(0xFF4A2E1B),
        groundWindowZ: 34,
        groundWindowH: 64,
      );
    case 'bank':
      return const _BuildingSpec(
        wall: Color(0xFFCDC7B6),
        trim: Color(0xFFF4F0E4),
        roof: Color(0xFF928E82),
        finish: _WallFinish.stone,
        roofStyle: _RoofStyle.flat,
        height: 188,
        floors: 1,
        pediment: true,
        porticoWidth: 272,
        columns: 4,
        doorColor: Color(0xFF4A3B2A),
        tallWindows: true,
        groundWindowZ: 22,
        groundWindowH: 68,
        signH: 20,
      );
    case 'mall':
      return const _BuildingSpec(
        wall: Color(0xFFD9B6C8),
        trim: Color(0xFFFFF6F9),
        roof: Color(0xFF57505D),
        finish: _WallFinish.panels,
        roofStyle: _RoofStyle.flat,
        height: 206,
        floors: 2,
        storefront: true,
        glassAtrium: true,
        fascia: Color(0xFF8E4C75),
        doorColor: Color(0xFF5A3A4D),
        roofUnits: true,
      );
    case 'police':
      return const _BuildingSpec(
        wall: Color(0xFFA9BACE),
        trim: Color(0xFFE8EEF5),
        roof: Color(0xFF3C4756),
        finish: _WallFinish.panels,
        roofStyle: _RoofStyle.flat,
        height: 186,
        floors: 2,
        storefront: true,
        fascia: Color(0xFF26456F),
        doorColor: Color(0xFF2E4A70),
      );
    case 'workplace':
      return const _BuildingSpec(
        wall: Color(0xFFF0CD80),
        trim: Color(0xFFFFF9EA),
        roof: Color(0xFF6C4B3A),
        finish: _WallFinish.brick,
        roofRise: 42,
        height: 168,
        floors: 1,
        storefront: true,
        awnings: true,
        awningA: Color(0xFFC85A32),
        awningB: Color(0xFFFBF1DC),
        doorColor: Color(0xFF5E3D27),
        chimney: true,
      );
    case 'computer':
      return const _BuildingSpec(
        wall: Color(0xFF8E80C1),
        trim: Color(0xFFE9E5F6),
        roof: Color(0xFF3D3B4D),
        finish: _WallFinish.panels,
        roofStyle: _RoofStyle.flat,
        height: 184,
        floors: 2,
        storefront: true,
        fascia: Color(0xFF54488A),
        doorColor: Color(0xFF39325A),
      );
    case 'hotel':
      return const _BuildingSpec(
        wall: Color(0xFFCBB8DF),
        trim: Color(0xFFFFF8F0),
        roof: Color(0xFF544A60),
        finish: _WallFinish.stone,
        roofStyle: _RoofStyle.flat,
        height: 214,
        floors: 3,
        storefront: true,
        awnings: true,
        awningA: Color(0xFF5B3F78),
        awningB: Color(0xFFF2E4C5),
        doorColor: Color(0xFF4A3358),
      );
    default:
      return _BuildingSpec(
        wall: base,
        trim: const Color(0xFFF3EEE2),
        roof: const Color(0xFF3E4652),
        finish: _WallFinish.brick,
        roofRise: 44,
        floors: 2,
        storefront: true,
        height: 178,
      );
  }
}

int _idSeed(String id) =>
    id.codeUnits.fold(17, (a, b) => (a * 31 + b) & 0x3fffffff);

double _hash01(int seed) {
  var x = (seed * 374761393 + 668265263) & 0x7fffffff;
  x = ((x ^ (x >> 13)) * 1274126177) & 0x7fffffff;
  x ^= x >> 16;
  return (x & 0xffff) / 65535.0;
}

double _groundTop(_BuildingSpec spec, double h) =>
    spec.floors > 1 ? 122.0 : h - 16.0;

_P3 _facePoint(_Face face, double u, double z, [double out = 0]) {
  final len = face.length;
  if (len <= 0.001) {
    return (face.ax + face.nx * out, face.ay + face.ny * out, z);
  }
  final ux = (face.bx - face.ax) / len;
  final uy = (face.by - face.ay) / len;
  return (
    face.ax + ux * u + face.nx * out,
    face.ay + uy * u + face.ny * out,
    z,
  );
}

/// Adds a flat polygon lying on a building's wall plane, parameterised by
/// (u, z). Used for pediments, emblems, clock faces and other non-rectangular
/// facade features.
void _addFacadePoly(
  List<_Item> items,
  _Frame f,
  _Face face,
  List<(double, double)> uz,
  Color color, {
  required double wallDepth,
  double out = 0.6,
  double bias = 0.14,
}) {
  final pts = [for (final p in uz) _facePoint(face, p.$1, p.$2, out)];
  _addWorldPoly(items, f, pts, color, sortDepth: wallDepth, bias: bias);
}

/// Adds a rectangular box protruding from a wall between u0..u1 and
/// z0..z1, starting [startOut] from the wall and ending [endOut] out.
void _addFacadeBlock(
  List<_Item> items,
  _Frame f,
  _Face face, {
  required double u0,
  required double u1,
  required double z0,
  required double z1,
  required double endOut,
  double startOut = 0,
  required Color color,
  Color? topColor,
  Map<_BoxSide, List<_Panel>> panels = const {},
  Color? cornice,
  double corniceH = 4,
  Color? plinth,
  double plinthH = 4,
  _WallFinish finish = _WallFinish.plain,
  double depthBias = 0,
  bool drawTop = true,
}) {
  if (u1 <= u0 || z1 <= z0 || endOut <= startOut) return;
  final mid = _faceBase(face, (u0 + u1) / 2);
  final l = _Local(mid.$1, mid.$2, face.nx, face.ny);
  final halfW = (u1 - u0) / 2;
  _addOrientedBox(
    items,
    f,
    l,
    s0: startOut,
    s1: endOut,
    t0: -halfW,
    t1: halfW,
    z0: z0,
    z1: z1,
    color: color,
    topColor: topColor,
    panels: panels,
    cornice: cornice,
    corniceH: corniceH,
    plinth: plinth,
    plinthH: plinthH,
    finish: finish,
    depthBias: depthBias,
    drawTop: drawTop,
  );
}

// --- Sign layout -----------------------------------------------------------

/// Where the building-name board sits on the entrance face.
(double z, double height, double width) _signLayout(
  _BuildingSpec spec,
  double L,
  double h,
) {
  if (spec.tower) {
    return (94.0, 18.0, math.min(72.0, L * 0.24));
  }
  if (spec.pediment) {
    final w = spec.porticoWidth > 0
        ? math.min(spec.porticoWidth - 44, 220.0)
        : math.min(L * 0.42, 220.0);
    return (h - 24.0, spec.signH, w);
  }
  if (spec.porch) {
    return (spec.signZ ?? 83, spec.signH, math.min(148.0, L * 0.4));
  }
  final w = spec.fascia != null
      ? math.min(L * 0.46, 226.0)
      : math.min(L * 0.5, 232.0);
  return (spec.signZ ?? 88, spec.signH, w);
}

Color _signBgFor(_BuildingSpec spec) {
  if (spec.pediment) return const Color(0xFF332E25);
  if (spec.porch) return const Color(0xFF3C2B1E);
  final fascia = spec.fascia;
  if (fascia != null) return _tone(fascia, -0.48);
  return const Color(0xFF2B2A2C);
}

// --- Windows and doors -----------------------------------------------------

(Color, Color, bool) _glassTone(_Frame f, int seed) {
  if (!f.windowsLit) {
    return (const Color(0xFF86B0D2), const Color(0xFFC4E0F2), false);
  }
  final chance = f.period == DayPeriod.evening ? 0.56 : 0.46;
  final lit = _hash01(seed) < chance;
  if (lit) {
    return (const Color(0xFFFFD37E), const Color(0xFFFFF0BC), true);
  }
  return (const Color(0xFF1C2941), const Color(0xFF33476A), false);
}

void _addWindowPanels(
  List<_Panel> panels, {
  required double u,
  required double z,
  required double w,
  required double h,
  required _BuildingSpec spec,
  required _Frame f,
  required int seed,
  bool shutters = false,
  bool stained = false,
  int mullions = 1,
}) {
  final trim = spec.trim;
  final casing = _tone(trim, -0.03);
  final frame = Color.lerp(trim, const Color(0xFF1A222E), 0.68)!;
  final frameDark = Color.lerp(frame, const Color(0xFF080B10), 0.35)!;
  final (glass, glassHi, _) = _glassTone(f, seed);

  // Sill shadow first, then the casing and deep frame.
  panels.add(
    _Panel(
      u: u - 9,
      z: z - 13,
      w: w + 18,
      h: 4,
      color: _tone(trim, -0.42),
      bias: 0.05,
    ),
  );
  panels.add(
    _Panel(u: u - 7, z: z - 7, w: w + 14, h: h + 14, color: casing, bias: 0.06),
  );
  panels.add(
    _Panel(
      u: u - 3.5,
      z: z - 3.5,
      w: w + 7,
      h: h + 7,
      color: frame,
      bias: 0.078,
    ),
  );

  if (stained) {
    const colors = [
      Color(0xFF2E7D8F),
      Color(0xFFD9A441),
      Color(0xFF8E4E8A),
      Color(0xFF4F8A5B),
    ];
    final stripW = (w - 3 * (mullions.clamp(1, 3))) / (mullions + 1);
    for (var i = 0; i <= mullions; i++) {
      final su = u + i * (stripW + 3);
      panels.add(
        _Panel(
          u: su,
          z: z,
          w: stripW,
          h: h,
          color: colors[i % colors.length],
          bias: 0.092,
        ),
      );
      panels.add(
        _Panel(
          u: su,
          z: z + h * 0.62,
          w: stripW,
          h: h * 0.38,
          color: _tone(colors[i % colors.length], 0.28),
          bias: 0.098,
        ),
      );
    }
  } else {
    panels.add(_Panel(u: u, z: z, w: w, h: h, color: glass, bias: 0.092));
    panels.add(
      _Panel(
        u: u,
        z: z + h * 0.62,
        w: w,
        h: h * 0.38,
        color: glassHi,
        bias: 0.10,
      ),
    );
    // Diagonal-feeling reflection strips.
    panels.add(
      _Panel(
        u: u + w * 0.12,
        z: z + h * 0.10,
        w: w * 0.18,
        h: h * 0.56,
        color: _tone(glassHi, 0.16),
        bias: 0.104,
      ),
    );
    panels.add(
      _Panel(
        u: u + w * 0.40,
        z: z + h * 0.10,
        w: w * 0.06,
        h: h * 0.40,
        color: _tone(glassHi, 0.10),
        bias: 0.104,
      ),
    );
  }

  // Mullions / muntins.
  panels.add(
    _Panel(
      u: u + w / 2 - 1.8,
      z: z,
      w: 3.6,
      h: h,
      color: frameDark,
      bias: 0.112,
    ),
  );
  if (mullions > 1) {
    final third = w / 3;
    panels.add(
      _Panel(
        u: u + third - 1.4,
        z: z,
        w: 2.8,
        h: h,
        color: frameDark,
        bias: 0.112,
      ),
    );
    panels.add(
      _Panel(
        u: u + third * 2 - 1.4,
        z: z,
        w: 2.8,
        h: h,
        color: frameDark,
        bias: 0.112,
      ),
    );
  }
  panels.add(
    _Panel(
      u: u,
      z: z + h * 0.52 - 1.5,
      w: w,
      h: 3,
      color: frameDark,
      bias: 0.112,
    ),
  );
  // Projecting sill ledge.
  panels.add(
    _Panel(
      u: u - 10,
      z: z - 9,
      w: w + 20,
      h: 5,
      color: _tone(trim, 0.12),
      bias: 0.12,
    ),
  );

  if (shutters) {
    final sh = spec.shutterColor ?? const Color(0xFF4E6852);
    final sw = math.max(10.0, w * 0.32);
    for (final side in const [-1.0, 1.0]) {
      final su = side < 0 ? u - 6 - sw : u + w + 6;
      panels.add(
        _Panel(u: su, z: z - 4, w: sw, h: h + 8, color: sh, bias: 0.084),
      );
      for (final frac in const [0.28, 0.5, 0.72]) {
        panels.add(
          _Panel(
            u: su + 2,
            z: z - 4 + (h + 8) * frac,
            w: sw - 4,
            h: 2.2,
            color: _tone(sh, -0.3),
            bias: 0.096,
          ),
        );
      }
    }
  }
}

void _addWindowRowInRegion(
  List<_Panel> panels, {
  required _Frame f,
  required _BuildingSpec spec,
  required int seedBase,
  required double a,
  required double b,
  required double z,
  required double h,
  required double ww,
  required double gap,
  bool shutters = false,
  bool stained = false,
  int mullions = 1,
}) {
  final span = b - a;
  if (span < ww - 0.5) return;
  final count = math.max(1, ((span + gap) / (ww + gap)).floor());
  final total = count * ww + (count - 1) * gap;
  final start = a + (span - total) / 2;
  for (var i = 0; i < count; i++) {
    final u = start + i * (ww + gap);
    _addWindowPanels(
      panels,
      u: u,
      z: z,
      w: ww,
      h: h,
      spec: spec,
      f: f,
      seed: seedBase + i * 131 + (u * 7).round(),
      shutters: shutters,
      stained: stained,
      mullions: mullions,
    );
  }
}

void _addUpperWindowRows(
  List<_Panel> panels, {
  required _Frame f,
  required _BuildingSpec spec,
  required int seedBase,
  required double L,
  required double h,
  bool shutters = false,
}) {
  if (spec.floors <= 1) return;
  final top = _groundTop(spec, h);
  final maxTop = spec.pediment ? h - 38.0 : h - 15.0;
  final rowH = (maxTop - top) / (spec.floors - 1);
  final ww = spec.stainedGlass ? 32.0 : 40.0;
  final count = math.max(1, ((L - 56 + 28) / 82).floor());
  final usable = L - 56 - ww;
  for (var fl = 1; fl < spec.floors; fl++) {
    final wh = (rowH - 11).clamp(22.0, 44.0);
    final z = top + (fl - 1) * rowH + (rowH - wh) / 2 + 1;
    for (var i = 0; i < count; i++) {
      final u = count == 1 ? (L - ww) / 2 : 28 + usable * i / (count - 1);
      _addWindowPanels(
        panels,
        u: u,
        z: z,
        w: ww,
        h: wh,
        spec: spec,
        f: f,
        seed: seedBase + fl * 197 + i * 71 + (u * 3).round(),
        shutters: shutters,
        stained: spec.stainedGlass,
        mullions: spec.stainedGlass ? 2 : 1,
      );
    }
  }
}

void _addFloorBands(
  List<_Panel> panels, {
  required _BuildingSpec spec,
  required double L,
  required double h,
}) {
  if (spec.floors > 1) {
    final top = _groundTop(spec, h);
    panels.add(
      _Panel(
        u: 0,
        z: top - 4,
        w: L,
        h: 6,
        color: _tone(spec.trim, -0.12),
        bias: 0.05,
      ),
    );
    panels.add(
      _Panel(
        u: 0,
        z: top - 7,
        w: L,
        h: 3,
        color: _tone(spec.trim, -0.4),
        bias: 0.048,
      ),
    );
  }
  // Corner boards give every block crisp, solid vertical edges.
  final corner = _tone(spec.trim, -0.16);
  panels.add(_Panel(u: 0, z: 14, w: 9, h: h - 30, color: corner, bias: 0.046));
  panels.add(
    _Panel(u: L - 9, z: 14, w: 9, h: h - 30, color: corner, bias: 0.046),
  );
}

void _addDoorPanels(
  List<_Panel> panels, {
  required double center,
  required double doorW,
  required double doorH,
  required _BuildingSpec spec,
  required _Frame f,
  required int seed,
}) {
  final trim = spec.trim;
  final frame = Color.lerp(trim, const Color(0xFF131923), 0.72)!;
  final doorC = spec.doorColor ?? const Color(0xFF6B4423);
  panels.add(
    _Panel(
      u: center - doorW / 2 - 9,
      z: 0,
      w: doorW + 18,
      h: doorH + 11,
      color: trim,
      bias: 0.06,
    ),
  );
  panels.add(
    _Panel(
      u: center - doorW / 2 - 4,
      z: 0,
      w: doorW + 8,
      h: doorH + 5,
      color: frame,
      bias: 0.082,
    ),
  );
  if (spec.storefront) {
    panels.add(
      _Panel(
        u: center - doorW / 2,
        z: 0,
        w: doorW,
        h: doorH,
        color: frame,
        bias: 0.098,
      ),
    );
    final (base, hi, _) = _glassTone(f, seed);
    final leafW = (doorW - 12) / 2;
    for (final side in const [-1.0, 1.0]) {
      final u = side < 0 ? center - doorW / 2 + 4 : center + 8;
      panels.add(
        _Panel(u: u, z: 9, w: leafW, h: doorH - 17, color: base, bias: 0.108),
      );
      panels.add(
        _Panel(
          u: u,
          z: doorH * 0.56,
          w: leafW,
          h: doorH * 0.44 - 8,
          color: hi,
          bias: 0.114,
        ),
      );
      final hu = side < 0 ? center - 9 : center + 5;
      panels.add(
        _Panel(
          u: hu,
          z: doorH * 0.39,
          w: 3.6,
          h: 15,
          color: const Color(0xFFD9C27A),
          bias: 0.124,
        ),
      );
    }
    panels.add(
      _Panel(u: center - 3, z: 4, w: 6, h: doorH - 4, color: frame, bias: 0.12),
    );
    panels.add(
      _Panel(
        u: center - doorW / 2 + 4,
        z: 0,
        w: doorW - 8,
        h: 7,
        color: const Color(0xFF8C949C),
        bias: 0.124,
      ),
    );
  } else {
    panels.add(
      _Panel(
        u: center - doorW / 2,
        z: 0,
        w: doorW,
        h: doorH,
        color: doorC,
        bias: 0.098,
      ),
    );
    final inset = 10.0;
    final panelW = doorW - inset * 2;
    panels.add(
      _Panel(
        u: center - panelW / 2,
        z: doorH * 0.46,
        w: panelW,
        h: doorH * 0.42,
        color: _tone(doorC, 0.10),
        bias: 0.108,
      ),
    );
    panels.add(
      _Panel(
        u: center - panelW / 2,
        z: 7,
        w: panelW,
        h: doorH * 0.28,
        color: _tone(doorC, -0.08),
        bias: 0.108,
      ),
    );
    final (base, hi, _) = _glassTone(f, seed);
    panels.add(
      _Panel(
        u: center - 16,
        z: doorH * 0.54,
        w: 32,
        h: doorH * 0.24,
        color: base,
        bias: 0.116,
      ),
    );
    panels.add(
      _Panel(
        u: center - 16,
        z: doorH * 0.54 + doorH * 0.12,
        w: 32,
        h: doorH * 0.12,
        color: hi,
        bias: 0.121,
      ),
    );
    panels.add(
      _Panel(
        u: center + doorW / 2 - 15,
        z: doorH * 0.37,
        w: 4,
        h: 13,
        color: const Color(0xFFD8B768),
        bias: 0.124,
      ),
    );
  }
}

void _addDisplayWindow(
  List<_Panel> panels, {
  required _Frame f,
  required _BuildingSpec spec,
  required int seed,
  required double u,
  required double z,
  required double w,
  required double h,
}) {
  final trim = spec.trim;
  final frame = Color.lerp(trim, const Color(0xFF1B2430), 0.68)!;
  final (base, hi, _) = _glassTone(f, seed);
  // Bulkhead from the ground to the sill.
  panels.add(
    _Panel(
      u: u - 6,
      z: 0,
      w: w + 12,
      h: z + 5,
      color: _tone(spec.wall, -0.24),
      bias: 0.05,
    ),
  );
  panels.add(
    _Panel(
      u: u - 8,
      z: z - 8,
      w: w + 16,
      h: 6,
      color: _tone(trim, -0.06),
      bias: 0.056,
    ),
  );
  panels.add(
    _Panel(u: u - 7, z: z - 7, w: w + 14, h: h + 14, color: trim, bias: 0.062),
  );
  panels.add(
    _Panel(
      u: u - 3.5,
      z: z - 3.5,
      w: w + 7,
      h: h + 7,
      color: frame,
      bias: 0.082,
    ),
  );
  panels.add(_Panel(u: u, z: z, w: w, h: h, color: base, bias: 0.098));
  panels.add(
    _Panel(u: u, z: z + h * 0.66, w: w, h: h * 0.34, color: hi, bias: 0.104),
  );
  panels.add(
    _Panel(
      u: u + w * 0.12,
      z: z + h * 0.12,
      w: w * 0.16,
      h: h * 0.60,
      color: _tone(hi, 0.18),
      bias: 0.108,
    ),
  );
  panels.add(
    _Panel(
      u: u + w * 0.34,
      z: z + h * 0.12,
      w: w * 0.055,
      h: h * 0.42,
      color: _tone(hi, 0.12),
      bias: 0.108,
    ),
  );
  final panes = w > 100 ? 3 : 2;
  for (var i = 1; i < panes; i++) {
    panels.add(
      _Panel(
        u: u + w * i / panes - 2,
        z: z,
        w: 4,
        h: h,
        color: frame,
        bias: 0.118,
      ),
    );
  }
  panels.add(
    _Panel(u: u, z: z + h * 0.52 - 1.5, w: w, h: 3, color: frame, bias: 0.118),
  );
}

// --- Small architectural helpers ------------------------------------------

void _addSignText(
  List<_Item> items,
  _Frame f, {
  required double wx,
  required double wy,
  required double wz,
  required double wallDepth,
  required String text,
  required double width,
  required double height,
  Color color = const Color(0xFFFFF6E4),
  FontWeight weight = FontWeight.w800,
}) {
  if (text.isEmpty) return;
  final cam = f.cam;
  final c = cam.toCam(wx, wy, wz);
  if (c.dep < _Cam.near * 1.6 || c.dep > 2100) return;
  final p = cam.project(c);
  if (p.dx < -180 ||
      p.dx > f.screen.width + 180 ||
      p.dy < -90 ||
      p.dy > f.screen.height + 90) {
    return;
  }
  final maxWidthPx = width * cam.focal / c.dep * 0.9;
  final px = (height * 0.72) * cam.focal / c.dep;
  final tp = _fittedText(text, color, weight, px, maxWidthPx);
  items.add(_LabelItem(center: p, painter: tp, depth: wallDepth - 0.34));
}

/// Horizontal underside/soffit quad spanning [u0]..[u1] on [face], from the
/// wall out to [out] at height [z]. Seen from below (canopies, porch roofs,
/// entablatures, balconies).
void _addSoffit(
  List<_Item> items,
  _Frame f,
  _Face face,
  double u0,
  double u1,
  double z,
  double out,
  Color color, {
  double bias = 0.03,
}) {
  if (f.cam.eyeZ > z + 0.5) return;
  final mid = _faceBase(face, (u0 + u1) / 2);
  final depth = f.cam.depthOf(
    mid.$1 + face.nx * (out / 2),
    mid.$2 + face.ny * (out / 2),
  );
  if (!depth.isFinite) return;
  _addWorldPoly(
    items,
    f,
    [
      _facePoint(face, u0, z, 0),
      _facePoint(face, u1, z, 0),
      _facePoint(face, u1, z, out),
      _facePoint(face, u0, z, out),
    ],
    color,
    sortDepth: depth,
    bias: bias,
  );
}

/// A square column built from a base block, shaft and capital.
void _addColumn(
  List<_Item> items,
  _Frame f,
  double wx,
  double wy,
  double z0,
  double z1,
  double size,
  Color color, {
  double depthBias = 0,
}) {
  final base = Rect.fromCenter(
    center: Offset(wx, wy),
    width: size + 9,
    height: size + 9,
  );
  _addRectBlock(
    items,
    f,
    base,
    z0,
    z0 + 8,
    _tone(color, -0.12),
    topColor: _tone(color, 0.04),
    depthBias: depthBias,
  );
  final shaft = Rect.fromCenter(
    center: Offset(wx, wy),
    width: size,
    height: size,
  );
  _addRectBlock(
    items,
    f,
    shaft,
    z0 + 8,
    z1 - 9,
    color,
    topColor: _tone(color, 0.08),
    depthBias: depthBias,
    drawTop: false,
  );
  final cap = Rect.fromCenter(
    center: Offset(wx, wy),
    width: size + 10,
    height: size + 10,
  );
  _addRectBlock(
    items,
    f,
    cap,
    z1 - 9,
    z1,
    _tone(color, 0.06),
    topColor: _tone(color, 0.14),
    depthBias: depthBias,
  );
}

/// Striped fabric awning projecting from a wall, with a scalloped valance.
void _addAwning(
  List<_Item> items,
  _Frame f,
  _Face face,
  double u0,
  double u1, {
  required double zWall,
  required double out,
  required double drop,
  required Color colorA,
  required Color colorB,
}) {
  if (u1 - u0 < 8) return;
  final stripes = math.max(3, ((u1 - u0) / 15).round());
  final sw = (u1 - u0) / stripes;
  final zOut = zWall - drop;
  for (var i = 0; i < stripes; i++) {
    final a0 = u0 + i * sw;
    final a1 = a0 + sw;
    final color = i.isEven ? colorA : colorB;
    final mid = _faceBase(face, (a0 + a1) / 2);
    final depth = f.cam.depthOf(
      mid.$1 + face.nx * (out * 0.5),
      mid.$2 + face.ny * (out * 0.5),
    );
    // Sloped canvas (drawn from both sides; mostly its underside is seen).
    _addWorldPoly(
      items,
      f,
      [
        _facePoint(face, a0, zWall, 0.5),
        _facePoint(face, a1, zWall, 0.5),
        _facePoint(face, a1, zOut, out),
        _facePoint(face, a0, zOut, out),
      ],
      _shaded(color, 0.82),
      sortDepth: depth + 2,
      bias: 0.04,
    );
    // Front valance hanging from the outer edge.
    _addWorldPoly(
      items,
      f,
      [
        _facePoint(face, a0, zOut, out),
        _facePoint(face, a1, zOut, out),
        _facePoint(face, a1, zOut - 10, out + 0.6),
        _facePoint(face, a0, zOut - 10, out + 0.6),
      ],
      color,
      sortDepth: depth,
      bias: 0.16,
    );
    _addWorldPoly(
      items,
      f,
      [
        _facePoint(face, a0, zOut - 10, out + 0.6),
        _facePoint(face, a1, zOut - 10, out + 0.6),
        _facePoint(face, a1, zOut - 13, out + 0.6),
        _facePoint(face, a0, zOut - 13, out + 0.6),
      ],
      _tone(color, -0.18),
      sortDepth: depth,
      bias: 0.18,
    );
  }
}

/// Round emblem plate (with a cross) mounted on the door facade.
void _addCrossPlate(
  List<_Item> items,
  _Frame f,
  _Face face,
  double u,
  double z,
  double radius,
  Color plate,
  Color cross,
) {
  final len = face.length;
  if (len <= 0.001) return;
  final ux = (face.bx - face.ax) / len;
  final uy = (face.by - face.ay) / len;
  final c = _facePoint(face, u, z, 1.0);
  final depth = f.cam.depthOf(c.$1, c.$2);
  _addDisc3D(
    items,
    f,
    center: c,
    ux: ux,
    uy: uy,
    radius: radius,
    color: plate,
    segments: 20,
    bias: 0.22,
    sortDepth: depth,
    strokeColor: _tone(plate, -0.35),
    strokeWidth: 1.6,
  );
  final bar = radius * 0.26;
  final arm = radius * 0.72;
  _addFacadePoly(
    items,
    f,
    face,
    [
      (u - bar, z - arm),
      (u + bar, z - arm),
      (u + bar, z + arm),
      (u - bar, z + arm),
    ],
    cross,
    wallDepth: depth,
    out: 1.2,
    bias: 0.30,
  );
  _addFacadePoly(
    items,
    f,
    face,
    [
      (u - arm, z - bar),
      (u + arm, z - bar),
      (u + arm, z + bar),
      (u - arm, z + bar),
    ],
    cross,
    wallDepth: depth,
    out: 1.25,
    bias: 0.32,
  );
}

/// Adds the church tower on the front of its wall. Every tower piece uses the
/// nearest wall corner as its depth, so the entire tower always paints after
/// the wall and its sides can never swap with the facade as the player moves.
void _addTowerInFront(
  List<_Item> items,
  _Frame f,
  _Face face,
  _BuildingSpec spec,
  LocationModel loc,
  int seed,
) {
  // The tower's faces sort on their own depth like the rest of the wall,
  // so a gate or prop standing in front of it stays in front when the
  // player looks along the wall at an angle.
  _addChurchTower(items, f, face, spec, loc, seed);
}

// --- Facade assembly -------------------------------------------------------

/// Exterior walls and painted facades sort this many depth units farther
/// away than their true mean depth. A gate stands 26 units in front of its
/// wall; seen obliquely, a wide wall strip's mean depth can otherwise be
/// nearer than the mean depth of a gate piece in front of it and the wall
/// paints over the gate. Pushing the wall back (rather than pulling the gate
/// forward) keeps trees, lamps and people in front of the gate correctly
/// sorted.
const double _wallSortPush = 12.0;

/// Buildings that have a generated front facade texture in
/// `assets/images/facades/<id>_front.png`. Side and rear walls keep the
/// drawn 3D wall finishes and windows.
const Set<String> _facadeBuildings = {
  'repair',
  'bookstore',
  'supermarket',
  'pizzahut',
  'hospital',
  'restaurant',
  'laundry',
  'school',
  'church',
  'home',
  'workplace',
  'bank',
  'mall',
  'police',
  'computer',
  'hotel',
};

/// Maps a generated facade image onto a whole wall face. The image covers
/// the wall from the ground to the roofline; faces whose left-to-right
/// direction runs opposite to the viewer's right are mirrored in U so the
/// facade is never flipped.
void _addFacadeTexture(
  List<_Item> items,
  _Frame f,
  _Face face,
  double z0,
  double z1,
  _AssetImage img,
) {
  final cam = f.cam;
  final len = face.length;
  if (len <= 0.001 || z1 <= z0) return;
  // Viewer's right when looking at this face from outside is (ny, -nx).
  final flip =
      (face.bx - face.ax) * face.ny - (face.by - face.ay) * face.nx < 0;
  final uA = flip ? 1.0 : 0.0;
  final uB = flip ? 0.0 : 1.0;
  final shade = _faceShade(face);
  final darken = ((1 - shade) * 1.15).clamp(0.0, 0.4);
  // Split the painted facade into narrow vertical strips, each sorted by its
  // own depth like the drawn wall chunks. One depth for the whole face let a
  // strip beside the doorway paint over the entrance gate when the player
  // stood in front of the gate and looked along the wall.
  const strip = 12.0;
  final count = math.max(1, (len / strip).ceil());
  for (var i = 0; i < count; i++) {
    final t0 = i / count;
    final t1 = (i + 1) / count;
    final x0 = face.ax + (face.bx - face.ax) * t0;
    final y0 = face.ay + (face.by - face.ay) * t0;
    final x1 = face.ax + (face.bx - face.ax) * t1;
    final y1 = face.ay + (face.by - face.ay) * t1;
    final vs = [
      cam.toCam(x0, y0, z0),
      cam.toCam(x1, y1, z0),
      cam.toCam(x1, y1, z1),
      cam.toCam(x0, y0, z1),
    ];
    final u0 = uA + (uB - uA) * t0;
    final u1 = uA + (uB - uA) * t1;
    final uvs = [Offset(u0, 1), Offset(u1, 1), Offset(u1, 0), Offset(u0, 0)];
    final depth = _polyDepth(vs);
    if (!depth.isFinite) continue;
    _addTexturedQuad(
      items,
      f,
      vs,
      uvs,
      img,
      darken: darken,
      sortDepth: depth + _wallSortPush,
    );
  }
}

void _addFacade(
  List<_Item> items,
  _Frame f,
  _Face face,
  LocationModel loc,
  _BuildingSpec spec,
  Rect rect,
  int seed, {
  required bool doorFace,
}) {
  final L = face.length;
  final midX = (face.ax + face.bx) * 0.5;
  final midY = (face.ay + face.by) * 0.5;
  if (!_inView(f, midX, midY, L * 0.5 + 30, maxDistance: 2300)) {
    return;
  }
  final h = spec.height;
  final panels = <_Panel>[];
  final center = L / 2;
  final doorH = spec.storefront ? 70.0 : 66.0;
  final doorW = spec.storefront ? 78.0 : 60.0;

  // Painted facade images replace the drawn front wall and its flat details
  // once they are decoded. The church tower and hotel marquee are real 3D
  // pieces that stick out from the wall, so they stay.
  final facadeTex = doorFace && _facadeBuildings.contains(loc.id)
      ? _assetImage('facades/${loc.id}_front.png')
      : null;
  if (facadeTex != null) {
    _addFacadeTexture(items, f, face, 0, h, facadeTex);
    if (doorFace && spec.tower) {
      _addTowerInFront(items, f, face, spec, loc, seed);
    }
    // The hotel facade picture already paints its own sign and canopy;
    // an extra 3D marquee sat on top of those letters.
    return;
  }

  _addFloorBands(panels, spec: spec, L: L, h: h);

  // Sign board placement on the flat facade.
  double? signZ;
  double signW = 0;
  final signH = spec.signH;
  if (doorFace && !spec.tower) {
    final layout = _signLayout(spec, L, h);
    signZ = layout.$1;
    signW = layout.$3;
    if (!spec.pediment) {
      final bg = _signBgFor(spec);
      final border = _tone(spec.trim, -0.26);
      panels.add(
        _Panel(
          u: center - signW / 2 - 6,
          z: signZ - 6,
          w: signW + 12,
          h: signH + 12,
          color: border,
          bias: 0.064,
        ),
      );
      panels.add(
        _Panel(
          u: center - signW / 2,
          z: signZ,
          w: signW,
          h: signH,
          color: bg,
          bias: 0.076,
        ),
      );
      panels.add(
        _Panel(
          u: center - signW / 2 + 3,
          z: signZ + 3,
          w: signW - 6,
          h: 1.8,
          color: _tone(bg, 0.26),
          bias: 0.084,
        ),
      );
    }
  }

  if (doorFace) {
    if (spec.fascia != null && spec.storefront) {
      panels.add(
        _Panel(u: 0, z: 80, w: L, h: 38, color: spec.fascia!, bias: 0.05),
      );
      panels.add(
        _Panel(
          u: 0,
          z: 80,
          w: L,
          h: 4,
          color: _tone(spec.fascia!, -0.28),
          bias: 0.056,
        ),
      );
      panels.add(
        _Panel(
          u: 0,
          z: 114,
          w: L,
          h: 4,
          color: _tone(spec.fascia!, 0.22),
          bias: 0.056,
        ),
      );
    }

    if (spec.glassAtrium) {
      _addAtriumPanels(
        panels,
        f: f,
        spec: spec,
        center: center,
        doorW: doorW,
        seed: seed,
      );
    } else if (spec.tower) {
      // Door and sign live on the tower; keep side windows clear of it.
      _addSideGroundWindows(
        panels,
        f: f,
        spec: spec,
        seedBase: seed + 3,
        L: L,
        center: center,
        doorW: 128.0,
      );
    } else {
      _addDoorPanels(
        panels,
        center: center,
        doorW: doorW,
        doorH: doorH,
        spec: spec,
        f: f,
        seed: seed + 7,
      );
      if (spec.storefront) {
        if (loc.id == 'repair') {
          _addGarageBay(panels, spec: spec, center: center);
          _addStoreWindowSide(
            panels,
            f: f,
            spec: spec,
            seed: seed + 11,
            a: center + doorW / 2 + 20,
            b: L - 24,
            awnings: null,
            captured: null,
          );
        } else {
          final windows = <(double, double)>[];
          _addStoreWindowSide(
            panels,
            f: f,
            spec: spec,
            seed: seed + 11,
            a: 24,
            b: center - doorW / 2 - 18,
            awnings: spec.awnings,
            captured: windows,
          );
          _addStoreWindowSide(
            panels,
            f: f,
            spec: spec,
            seed: seed + 457,
            a: center + doorW / 2 + 18,
            b: L - 24,
            awnings: spec.awnings,
            captured: windows,
          );
          if (spec.awnings) {
            for (final (u, w) in windows) {
              _addAwning(
                items,
                f,
                face,
                u - 8,
                u + w + 8,
                zWall: 82,
                out: 24,
                drop: 18,
                colorA: spec.awningA,
                colorB: spec.awningB,
              );
            }
            _addAwning(
              items,
              f,
              face,
              center - doorW / 2 - 10,
              center + doorW / 2 + 10,
              zWall: 86,
              out: 22,
              drop: 16,
              colorA: spec.awningA,
              colorB: spec.awningB,
            );
          }
        }
      } else {
        _addSideGroundWindows(
          panels,
          f: f,
          spec: spec,
          seedBase: seed + 3,
          L: L,
          center: center,
          doorW: doorW,
        );
      }
    }
  } else {
    // Side and rear walls: regular windows along the ground floor.
    final gz = spec.floors > 1 ? 34.0 : spec.groundWindowZ;
    final gh = spec.floors > 1 ? 46.0 : spec.groundWindowH;
    _addWindowRowInRegion(
      panels,
      f: f,
      spec: spec,
      seedBase: seed + face.ax.round() + face.ay.round(),
      a: 24,
      b: L - 24,
      z: gz,
      h: gh,
      ww: spec.stainedGlass ? 30.0 : 40.0,
      gap: 32,
      shutters: spec.shutters,
      stained: spec.stainedGlass,
      mullions: spec.stainedGlass ? 2 : 1,
    );
  }

  _addUpperWindowRows(
    panels,
    f: f,
    spec: spec,
    seedBase: seed + face.ax.round(),
    L: L,
    h: h,
    shutters: spec.shutters,
  );

  final wallMid = _faceBase(face, center);
  final wallDepth = f.cam.depthOf(wallMid.$1, wallMid.$2);

  _addWall3(
    items,
    f,
    face,
    0,
    h,
    spec.wall,
    cornice: _tone(spec.trim, -0.04),
    corniceH: spec.roofStyle == _RoofStyle.flat ? 12 : 9,
    plinth: _tone(spec.wall, -0.30),
    plinthH: 11,
    panels: panels,
    finish: spec.finish,
    chunk: 12,
    depthBias: -_wallSortPush,
  );

  if (!doorFace) return;

  // Flush sign text (pediment signs are drawn on the entablature below).
  if (!spec.tower && !spec.pediment && signZ != null) {
    final p = _facePoint(face, center, signZ + signH / 2, 0.9);
    _addSignText(
      items,
      f,
      wx: p.$1,
      wy: p.$2,
      wz: p.$3,
      wallDepth: wallDepth,
      text: loc.name,
      width: signW,
      height: signH,
      color: const Color(0xFFFFF6E4),
    );
  }

  if (spec.pediment) {
    _addPortico(items, f, face, spec, loc, h, center, seed, wallDepth);
  }
  if (spec.porch) {
    _addPorch(items, f, face, spec, center, wallDepth);
  }
  if (spec.emblem == 'cross' && !spec.pediment) {
    final p = _facePoint(face, center, h + 26, 0.6);
    _addCrossPlate(
      items,
      f,
      face,
      center,
      h + 24,
      25,
      const Color(0xFFF8F8F5),
      const Color(0xFFD42A24),
    );
    // (p computed for clarity; plate uses facade coordinates)
    assert(p.$3 > 0);
  }
  if (spec.tower) {
    _addTowerInFront(items, f, face, spec, loc, seed);
  }
  if (loc.id == 'hotel') {
    _addMarquee(items, f, face, center, doorW);
  }
}

void _addSideGroundWindows(
  List<_Panel> panels, {
  required _Frame f,
  required _BuildingSpec spec,
  required int seedBase,
  required double L,
  required double center,
  required double doorW,
}) {
  final z = spec.groundWindowZ;
  final h = spec.groundWindowH;
  final ww = spec.stainedGlass ? 30.0 : 42.0;
  final gap = spec.stainedGlass ? 24.0 : 26.0;
  const margin = 24.0;
  final clear = doorW / 2 + 18;
  for (final side in const [-1.0, 1.0]) {
    final a = side < 0 ? margin : center + clear;
    final b = side < 0 ? center - clear : L - margin;
    if (b - a < ww) continue;
    _addWindowRowInRegion(
      panels,
      f: f,
      spec: spec,
      seedBase: seedBase + (side < 0 ? 0 : 911),
      a: a,
      b: b,
      z: z,
      h: h,
      ww: ww,
      gap: gap,
      shutters: spec.shutters,
      stained: spec.stainedGlass,
      mullions: spec.stainedGlass ? 2 : 1,
    );
  }
}

void _addStoreWindowSide(
  List<_Panel> panels, {
  required _Frame f,
  required _BuildingSpec spec,
  required int seed,
  required double a,
  required double b,
  required bool? awnings,
  required List<(double, double)>? captured,
}) {
  final span = b - a;
  if (span < 44) return;
  const gap = 16.0;
  final n = span > 190 ? 2 : 1;
  final eachW = (span - gap * (n - 1)) / n;
  for (var i = 0; i < n; i++) {
    final u = a + i * (eachW + gap);
    _addDisplayWindow(
      panels,
      f: f,
      spec: spec,
      seed: seed + i * 53,
      u: u,
      z: 28,
      w: eachW,
      h: 46,
    );
    captured?.add((u, eachW));
  }
}

void _addGarageBay(
  List<_Panel> panels, {
  required _BuildingSpec spec,
  required double center,
}) {
  // Roll-up garage door on the left half of the repair shop.
  final u = math.max(22.0, center - 190.0);
  const w = 130.0;
  const h = 68.0;
  panels.add(
    _Panel(
      u: u - 8,
      z: 0,
      w: w + 16,
      h: h + 10,
      color: _tone(spec.trim, -0.12),
      bias: 0.06,
    ),
  );
  panels.add(
    _Panel(u: u, z: 0, w: w, h: h, color: _tone(spec.wall, -0.08), bias: 0.08),
  );
  for (var z = 8.0; z < h; z += 9) {
    panels.add(
      _Panel(
        u: u,
        z: z,
        w: w,
        h: 2.4,
        color: _tone(spec.wall, -0.34),
        bias: 0.09,
      ),
    );
    panels.add(
      _Panel(
        u: u,
        z: z + 2.4,
        w: w,
        h: 1.4,
        color: _tone(spec.wall, 0.24),
        bias: 0.091,
      ),
    );
  }
  panels.add(
    _Panel(
      u: u,
      z: h - 10,
      w: w,
      h: 4,
      color: const Color(0xFFF2C230),
      bias: 0.1,
    ),
  );
  panels.add(
    _Panel(
      u: u + w / 2 - 12,
      z: 4,
      w: 24,
      h: 5,
      color: const Color(0xFF2B2B2B),
      bias: 0.1,
    ),
  );
}

void _addAtriumPanels(
  List<_Panel> panels, {
  required _Frame f,
  required _BuildingSpec spec,
  required double center,
  required double doorW,
  required int seed,
}) {
  const w = 250.0;
  const z0 = 6.0;
  const z1 = 116.0;
  final u0 = center - w / 2;
  final frame = Color.lerp(spec.trim, const Color(0xFF1B2430), 0.72)!;
  panels.add(
    _Panel(
      u: u0 - 10,
      z: z0 - 6,
      w: w + 20,
      h: z1 - z0 + 12,
      color: frame,
      bias: 0.058,
    ),
  );
  // Rows of glazing with a light glass gradient: darker at the base, sky
  // reflection higher up.
  final lit = f.windowsLit;
  final rows = 4;
  final cols = 5;
  final gx = (w - 12) / cols;
  final gz = (z1 - z0 - 12) / rows;
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final base = lit
          ? Color.lerp(
              const Color(0xFF23304F),
              const Color(0xFFFFD98A),
              0.25 + r * 0.08,
            )!
          : Color.lerp(
              const Color(0xFF4E7396),
              const Color(0xFFB9DDF5),
              r / (rows - 1),
            )!;
      panels.add(
        _Panel(
          u: u0 + 6 + c * gx,
          z: z0 + 6 + r * gz,
          w: gx - 5,
          h: gz - 5,
          color: base,
          bias: 0.066,
        ),
      );
      panels.add(
        _Panel(
          u: u0 + 6 + c * gx + 3,
          z: z0 + 6 + r * gz + gz * 0.55,
          w: (gx - 5) * 0.55,
          h: gz * 0.26,
          color: _tone(base, 0.20),
          bias: 0.070,
        ),
      );
    }
  }
  // Entrance doors at the bottom centre.
  _addDoorPanels(
    panels,
    center: center,
    doorW: doorW + 22,
    doorH: doorHForAtrium,
    spec: spec,
    f: f,
    seed: seed + 19,
  );
  // Wide white canopy band over the glass.
  panels.add(
    _Panel(u: u0 - 16, z: 112, w: w + 32, h: 12, color: spec.trim, bias: 0.074),
  );
  panels.add(
    _Panel(
      u: u0 - 16,
      z: 112,
      w: w + 32,
      h: 3,
      color: _tone(spec.trim, -0.28),
      bias: 0.078,
    ),
  );
}

const double doorHForAtrium = 60;

void _addPortico(
  List<_Item> items,
  _Frame f,
  _Face face,
  _BuildingSpec spec,
  LocationModel loc,
  double h,
  double center,
  int seed,
  double wallDepth,
) {
  final w = spec.porticoWidth > 0 ? spec.porticoWidth : 200.0;
  const entH = 32.0;
  final entZ0 = h - entH;
  const out = 26.0;
  // Steps (kept shallow so the entrance gate stays clear).
  final steps = _tone(spec.wall, 0.04);
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - w / 2 - 8,
    u1: center + w / 2 + 8,
    z0: 0,
    z1: 4.5,
    endOut: 13,
    color: steps,
    topColor: _tone(steps, 0.14),
    plinth: _tone(steps, -0.2),
    plinthH: 2,
  );
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - w / 2,
    u1: center + w / 2,
    z0: 4.5,
    z1: 9,
    endOut: 8,
    color: steps,
    topColor: _tone(steps, 0.12),
  );

  // Columns.
  final colCount = spec.columns < 2 ? 2 : spec.columns;
  final xs = <double>[];
  if (colCount == 2) {
    xs.addAll([-w / 2 + 12, w / 2 - 12]);
  } else if (colCount == 4) {
    final outer = w / 2 - 12;
    final inner = math.max(84.0, w / 2 - 86);
    xs.addAll([-outer, -inner, inner, outer]);
  } else {
    final outer = w / 2 - 12;
    for (var i = 0; i < colCount; i++) {
      xs.add(-outer + (i * 2 * outer) / (colCount - 1));
    }
  }
  final colColor = _tone(spec.trim, 0.06);
  for (final dx in xs) {
    final p = _facePoint(face, center + dx, 0, 16);
    _addColumn(items, f, p.$1, p.$2, 9, entZ0, 16, colColor);
  }

  // Entablature beam carrying the sign board on its face.
  final signZ = h - 24.0;
  final signH = spec.signH;
  final signW = _signLayout(spec, face.length, h).$3;
  final bg = _signBgFor(spec);
  final cu = w / 2 + 8;
  final entPanels = <_Panel>[
    _Panel(
      u: cu - signW / 2 - 6,
      z: signZ - 4,
      w: signW + 12,
      h: signH + 8,
      color: _tone(spec.trim, -0.3),
      bias: 0.06,
    ),
    _Panel(
      u: cu - signW / 2,
      z: signZ,
      w: signW,
      h: signH,
      color: bg,
      bias: 0.074,
    ),
  ];
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - w / 2 - 8,
    u1: center + w / 2 + 8,
    z0: entZ0,
    z1: h,
    endOut: out,
    color: _tone(spec.trim, -0.02),
    cornice: _tone(spec.trim, 0.14),
    corniceH: 5,
    plinth: _tone(spec.trim, -0.22),
    plinthH: 4,
    panels: {_BoxSide.front: entPanels},
    drawTop: false,
  );
  _addSoffit(
    items,
    f,
    face,
    center - w / 2 - 8,
    center + w / 2 + 8,
    entZ0,
    out,
    _tone(spec.trim, -0.34),
  );

  // Pediment triangle above the entablature.
  final frontMid = _facePoint(face, center, h, out);
  final pedDepth = f.cam.depthOf(frontMid.$1, frontMid.$2);
  final baseHalf = w / 2 + 10;
  final rise = 36.0;
  _addWorldPoly(
    items,
    f,
    [
      _facePoint(face, center - baseHalf, h, out - 0.2),
      _facePoint(face, center - baseHalf, h, 0.6),
      _facePoint(face, center, h + rise, 0.6),
      _facePoint(face, center + baseHalf, h, 0.6),
      _facePoint(face, center + baseHalf, h, out - 0.2),
    ],
    _tone(spec.trim, -0.06),
    sortDepth: pedDepth,
    bias: 0.04,
  );
  _addFacadePoly(
    items,
    f,
    face,
    [
      (center - baseHalf + 16, h + 2),
      (center + baseHalf - 16, h + 2),
      (center, h + rise - 7),
    ],
    _tone(spec.trim, -0.2),
    wallDepth: pedDepth,
    out: out + 0.3,
    bias: 0.08,
  );
  // Small medallion in the pediment.
  final med = _facePoint(face, center, h + 14, out + 0.4);
  _addDisc3D(
    items,
    f,
    center: med,
    ux: 1,
    uy: 0,
    radius: 8,
    color: _tone(spec.trim, -0.34),
    segments: 14,
    bias: 0.14,
    sortDepth: pedDepth,
  );

  // Sign text sits on the entablature's front face.
  final textP = _facePoint(face, center, signZ + signH / 2, out + 0.3);
  final textDepth = f.cam.depthOf(textP.$1, textP.$2);
  _addSignText(
    items,
    f,
    wx: textP.$1,
    wy: textP.$2,
    wz: textP.$3,
    wallDepth: textDepth,
    text: loc.name,
    width: signW,
    height: signH,
    color: const Color(0xFFFFF6E4),
  );
}

void _addPorch(
  List<_Item> items,
  _Frame f,
  _Face face,
  _BuildingSpec spec,
  double center,
  double wallDepth,
) {
  const halfW = 68.0;
  const deckOut = 18.0;
  final deck = _tone(const Color(0xFF8A623F), 0.02);
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - halfW,
    u1: center + halfW,
    z0: 0,
    z1: 9,
    endOut: deckOut,
    color: deck,
    topColor: _tone(deck, 0.16),
    plinth: _tone(deck, -0.28),
    plinthH: 5,
  );
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - 28,
    u1: center + 28,
    z0: 0,
    z1: 5,
    endOut: 24,
    color: _tone(deck, -0.08),
    topColor: _tone(deck, 0.08),
  );
  final postColor = _tone(spec.trim, -0.06);
  for (final side in const [-1.0, 1.0]) {
    final p = _facePoint(face, center + side * 60, 0, 14.5);
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(p.$1, p.$2), width: 8, height: 8),
      9,
      88,
      postColor,
      cornice: _tone(postColor, 0.14),
      corniceH: 5,
      plinth: _tone(postColor, -0.24),
      plinthH: 8,
      drawTop: false,
    );
    // Side rail and balusters between wall and post.
    final wallP = _facePoint(face, center + side * 60, 0, 0);
    final midP = _facePoint(face, center + side * 60, 0, 7.2);
    final alongY = (midP.$2 - wallP.$2).abs() > (midP.$1 - wallP.$1).abs();
    Rect railRect(double z, double h, double outAmt, double thick) {
      final c = _facePoint(face, center + side * 60, 0, outAmt);
      return alongY
          ? Rect.fromCenter(
              center: Offset(c.$1, c.$2),
              width: thick,
              height: 15,
            )
          : Rect.fromCenter(
              center: Offset(c.$1, c.$2),
              width: 15,
              height: thick,
            );
    }

    _addRectBlock(
      items,
      f,
      railRect(0, 0, 7.5, 4),
      25,
      30,
      _tone(postColor, -0.04),
      drawTop: true,
    );
    for (final o in const [2.5, 7.5, 12.5]) {
      final c = _facePoint(face, center + side * 60, 0, o);
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(c.$1, c.$2), width: 3, height: 3),
        9,
        25,
        _tone(postColor, -0.12),
        drawTop: false,
      );
    }
  }
  // Porch roof and soffit.
  final roofColor = spec.roof;
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - 74,
    u1: center + 74,
    z0: 88,
    z1: 95,
    endOut: 22,
    color: roofColor,
    cornice: _tone(spec.trim, 0.08),
    corniceH: 3,
    drawTop: false,
  );
  _addSoffit(
    items,
    f,
    face,
    center - 74,
    center + 74,
    88,
    22,
    _tone(spec.trim, -0.3),
    bias: 0.02,
  );
  // Gable peak face above the porch roof.
  final frontP = _facePoint(face, center, 95, 22);
  final peakDepth = f.cam.depthOf(frontP.$1, frontP.$2);
  _addWorldPoly(
    items,
    f,
    [
      _facePoint(face, center - 74, 95, 22),
      _facePoint(face, center + 74, 95, 22),
      _facePoint(face, center, 119, 22),
    ],
    _tone(spec.wall, -0.08),
    sortDepth: peakDepth,
    bias: 0.06,
  );
  _addWorldPoly(
    items,
    f,
    [
      _facePoint(face, center - 64, 97, 22.1),
      _facePoint(face, center + 64, 97, 22.1),
      _facePoint(face, center, 114, 22.1),
    ],
    _tone(spec.trim, -0.1),
    sortDepth: peakDepth,
    bias: 0.08,
  );
}

void _addMarquee(
  List<_Item> items,
  _Frame f,
  _Face face,
  double center,
  double doorW,
) {
  const halfW = 76.0;
  const out = 22.0;
  const z = 78.0;
  _addFacadeBlock(
    items,
    f,
    face,
    u0: center - halfW,
    u1: center + halfW,
    z0: z,
    z1: z + 9,
    endOut: out,
    color: const Color(0xFF4E3A6E),
    cornice: const Color(0xFFD9B85C),
    corniceH: 3,
    panels: {
      _BoxSide.front: [
        _Panel(
          u: 8,
          z: z + 2,
          w: halfW * 2 - 16,
          h: 5,
          color: const Color(0xFFFFE7A6),
          bias: 0.1,
        ),
      ],
    },
    drawTop: false,
  );
  _addSoffit(
    items,
    f,
    face,
    center - halfW,
    center + halfW,
    z,
    out,
    const Color(0xFF3A2B54),
    bias: 0.02,
  );
  // Warm bulbs under the canopy at night.
  for (var i = 0; i < 5; i++) {
    final p = _facePoint(face, center - halfW + 16 + i * 30, z - 1, out * 0.62);
    _addSphere(
      items,
      f,
      p.$1,
      p.$2,
      p.$3,
      3.2,
      f.lampsOn ? const Color(0xFFFFE08A) : const Color(0xFFE8DCC0),
      bias: 0.5,
      highlight: 0.6,
    );
    if (f.lampsOn) {
      _addGlow(
        items,
        f,
        p.$1,
        p.$2,
        p.$3,
        22,
        const Color(0xFFFFD98A).withValues(alpha: 0.35),
      );
    }
  }
}

// --- Landmark extras: church tower, school cupola --------------------------

void _addChurchTower(
  List<_Item> items,
  _Frame f,
  _Face face,
  _BuildingSpec spec,
  LocationModel loc,
  int seed,
) {
  final L = face.length;
  final base = _faceBase(face, L / 2);
  final l = _Local(base.$1, base.$2, face.nx, face.ny);
  const halfW = churchTowerHalfWidth;
  const s0 = -26.0;
  const s1 = churchTowerDepth;
  const top = 292.0;
  final front = <_Panel>[];
  _addDoorPanels(
    front,
    center: halfW,
    doorW: 58,
    doorH: 76,
    spec: spec,
    f: f,
    seed: seed + 5,
  );
  // Kept above the gate's gothic arch apex (128) and clear of the hovering
  // entry arrow so the gate never crosses the lettering when seen obliquely.
  const signZ = 142.0;
  const signH = 18.0;
  const signW = 66.0;
  const roseZ = 184.0;
  front.add(
    _Panel(
      u: halfW - signW / 2 - 5,
      z: signZ - 5,
      w: signW + 10,
      h: signH + 10,
      color: _tone(spec.trim, -0.3),
      bias: 0.064,
    ),
  );
  front.add(
    _Panel(
      u: halfW - signW / 2,
      z: signZ,
      w: signW,
      h: signH,
      color: const Color(0xFF33261B),
      bias: 0.078,
    ),
  );
  // Belfry openings with louvre slats.
  for (var i = 0; i < 3; i++) {
    final u = 10.0 + i * 27.0;
    const bw = 18.0;
    front.add(
      _Panel(
        u: u - 4,
        z: 214,
        w: bw + 8,
        h: 58,
        color: _tone(spec.trim, -0.12),
        bias: 0.064,
      ),
    );
    front.add(
      _Panel(
        u: u,
        z: 218,
        w: bw,
        h: 50,
        color: const Color(0xFF1F242C),
        bias: 0.078,
      ),
    );
    for (var z = 224.0; z < 266; z += 7) {
      front.add(
        _Panel(
          u: u,
          z: z,
          w: bw,
          h: 2.4,
          color: _tone(spec.trim, -0.25),
          bias: 0.09,
        ),
      );
    }
  }
  List<_Panel> sidePanels() {
    final p = <_Panel>[];
    const faceLen = s1 - s0;
    for (var i = 0; i < 2; i++) {
      final u = 8.0 + i * 21.0;
      const bw = 14.0;
      p.add(
        _Panel(
          u: u - 4,
          z: 214,
          w: bw + 8,
          h: 58,
          color: _tone(spec.trim, -0.12),
          bias: 0.064,
        ),
      );
      p.add(
        _Panel(
          u: u,
          z: 218,
          w: bw,
          h: 50,
          color: const Color(0xFF1F242C),
          bias: 0.078,
        ),
      );
      for (var z = 224.0; z < 266; z += 7) {
        p.add(
          _Panel(
            u: u,
            z: z,
            w: bw,
            h: 2.4,
            color: _tone(spec.trim, -0.25),
            bias: 0.09,
          ),
        );
      }
    }
    assert(faceLen > 0);
    return p;
  }

  _addOrientedBox(
    items,
    f,
    l,
    s0: s0,
    s1: s1,
    t0: -halfW,
    t1: halfW,
    z0: 0,
    z1: top,
    color: spec.wall,
    finish: _WallFinish.stone,
    cornice: spec.trim,
    corniceH: 10,
    plinth: _tone(spec.wall, -0.30),
    plinthH: 14,
    panels: {
      _BoxSide.front: front,
      _BoxSide.left: sidePanels(),
      _BoxSide.right: sidePanels(),
    },
    chunk: 8,
    // The tower face stands just behind the entrance gate line; nudging its
    // sort depth back like the wall keeps the gate and its arch in front of
    // it while the tower still sorts in front of the church wall it
    // protrudes from.
    depthBias: -_wallSortPush,
    drawTop: false,
  );
  // Depth of the front face at its nearest point across a horizontal span,
  // so badges and signs mounted on the tower stay in front of every chunk
  // of the face when the player looks along the wall at an angle.
  double frontSpanDepth(double halfSpan) {
    final a = l.xy(s1, -halfSpan);
    final b = l.xy(s1, halfSpan);
    return _wallSortPush +
        math.min(
          f.cam.depthOf(a.$1, a.$2),
          f.cam.depthOf(b.$1, b.$2),
        );
  }

  final frontDepth = frontSpanDepth(20);
  // Stained rose window above the door.
  final roseC = l.p(s1 + 0.15, 0, roseZ);
  _addDisc3D(
    items,
    f,
    center: roseC,
    ux: l.rx,
    uy: l.ry,
    radius: 18,
    color: const Color(0xFF274E7A),
    segments: 12,
    bias: 0.3,
    sortDepth: frontDepth,
    strokeColor: const Color(0xFFD9B85C),
    strokeWidth: 2.4,
  );
  const petalColors = [
    Color(0xFFC9453D),
    Color(0xFFE0B33A),
    Color(0xFF4E8C6A),
    Color(0xFF8A5FA8),
    Color(0xFFE0B33A),
    Color(0xFFC9453D),
  ];
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    final pc = l.p(s1 + 0.2, math.cos(a) * 9.5, roseZ + math.sin(a) * 9.5);
    _addDisc3D(
      items,
      f,
      center: pc,
      ux: l.rx,
      uy: l.ry,
      radius: 4.6,
      color: petalColors[i],
      segments: 8,
      bias: 0.36,
      sortDepth: frontDepth,
    );
  }
  final textP = l.p(s1 + 0.25, 0, signZ + signH / 2);
  _addSignText(
    items,
    f,
    wx: textP.$1,
    wy: textP.$2,
    wz: textP.$3,
    wallDepth: frontSpanDepth(signW / 2 + 2),
    text: loc.name,
    width: signW,
    height: signH,
  );

  // Spire: four triangular slate slopes rising from the tower top.
  final apex = l.p(-1, 0, 432);
  final fl = l.p(s1, -halfW, top);
  final fr = l.p(s1, halfW, top);
  final bl = l.p(s0, -halfW, top);
  final br = l.p(s0, halfW, top);
  final roof = spec.roof;
  _addRoofSlope(items, f, [br, bl, apex], _tone(roof, -0.24), cull: false);
  _addRoofSlope(items, f, [bl, fl, apex], _tone(roof, -0.04), cull: false);
  _addRoofSlope(items, f, [fr, br, apex], _tone(roof, -0.08), cull: false);
  _addRoofSlope(items, f, [fl, fr, apex], _tone(roof, 0.14), cull: false);
  final apexDepth = f.objectDepth ?? f.cam.depthOf(apex.$1, apex.$2);
  // Gold finial cross.
  _addPolyline3D(
    items,
    f,
    [(apex.$1, apex.$2, apex.$3 - 4), (apex.$1, apex.$2, apex.$3 + 34)],
    color: const Color(0xFFE8C25A),
    widthWorld: 3.6,
    minPx: 1.6,
    maxPx: 6,
    sortDepth: apexDepth - 2,
    bias: 2.2,
  );
  _addPolyline3D(
    items,
    f,
    [l.p(-1, -11, 432 + 22), l.p(-1, 11, 432 + 22)],
    color: const Color(0xFFE8C25A),
    widthWorld: 3.4,
    minPx: 1.4,
    maxPx: 5.5,
    sortDepth: apexDepth - 2,
    bias: 2.2,
  );
  _addSphere(
    items,
    f,
    apex.$1,
    apex.$2,
    apex.$3,
    5.5,
    const Color(0xFFE8C25A),
    sortDepth: apexDepth,
    bias: 2.4,
    rim: const Color(0xFF8A6A1E),
  );
}

void _addSchoolCupola(
  List<_Item> items,
  _Frame f,
  Rect rect,
  _BuildingSpec spec,
  double h,
) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  const half = 30.0;
  final topZ = h + 42.0;
  final box = Rect.fromCenter(
    center: Offset(cx, cy),
    width: half * 2,
    height: half * 2,
  );
  _addRectBlock(
    items,
    f,
    box,
    h,
    topZ,
    spec.trim,
    cornice: _tone(spec.wall, 0.04),
    corniceH: 7,
    plinth: _tone(spec.trim, -0.2),
    plinthH: 6,
  );
  // Arched louvre windows on the sides.
  final sidePanels = <_Panel>[
    _Panel(
      u: 22,
      z: h + 15,
      w: 16,
      h: 18,
      color: const Color(0xFF2B3440),
      bias: 0.1,
    ),
    _Panel(
      u: 24,
      z: h + 17,
      w: 12,
      h: 2,
      color: const Color(0xFF48525F),
      bias: 0.11,
    ),
    _Panel(
      u: 24,
      z: h + 22,
      w: 12,
      h: 2,
      color: const Color(0xFF48525F),
      bias: 0.11,
    ),
    _Panel(
      u: 24,
      z: h + 27,
      w: 12,
      h: 2,
      color: const Color(0xFF48525F),
      bias: 0.11,
    ),
  ];
  for (final face in _boxFaces(box)) {
    if (!face.faces(f.cam)) continue;
    _addWall3(
      items,
      f,
      face,
      h + 7,
      topZ - 7,
      spec.trim,
      panels: sidePanels,
      chunk: 999,
      depthBias: 0.02,
    );
  }
  final apex = (cx, cy, topZ + 50);
  final roof = spec.roof;
  final c1 = (cx - half - 4, cy - half - 4, topZ);
  final c2 = (cx + half + 4, cy - half - 4, topZ);
  final c3 = (cx + half + 4, cy + half + 4, topZ);
  final c4 = (cx - half - 4, cy + half + 4, topZ);
  _addRoofSlope(
    items,
    f,
    [c1, c2, apex],
    _tone(roof, -0.06),
    cull: false,
    edge: _tone(roof, -0.3),
  );
  _addRoofSlope(
    items,
    f,
    [c2, c3, apex],
    _tone(roof, -0.18),
    cull: false,
    edge: _tone(roof, -0.3),
  );
  _addRoofSlope(
    items,
    f,
    [c3, c4, apex],
    _tone(roof, 0.06),
    cull: false,
    edge: _tone(roof, -0.3),
  );
  _addRoofSlope(
    items,
    f,
    [c4, c1, apex],
    _tone(roof, 0.12),
    cull: false,
    edge: _tone(roof, -0.3),
  );

  // Clock faces on all four sides.
  for (final dir in const [-1.0, 1.0]) {
    final yC = cy + dir * (half + 0.25);
    final depth = f.cam.depthOf(cx, yC);
    _addDisc3D(
      items,
      f,
      center: (cx, yC, h + 24),
      ux: 1,
      uy: 0,
      radius: 13,
      color: const Color(0xFFF7F1DF),
      segments: 18,
      bias: 0.28,
      sortDepth: depth,
      strokeColor: const Color(0xFF3A3328),
      strokeWidth: 2.2,
    );
    _addPolyline3D(
      items,
      f,
      [(cx, yC, h + 24), (cx, yC, h + 33), (cx + 7, yC, h + 27)],
      color: const Color(0xFF2B2620),
      widthWorld: 2.4,
      sortDepth: depth - 0.03,
      bias: 0.34,
      maxPx: 4,
    );
    final xC = cx + dir * (half + 0.25);
    final xDepth = f.cam.depthOf(xC, cy);
    _addDisc3D(
      items,
      f,
      center: (xC, cy, h + 24),
      ux: 0,
      uy: 1,
      radius: 13,
      color: const Color(0xFFF7F1DF),
      segments: 18,
      bias: 0.28,
      sortDepth: xDepth,
      strokeColor: const Color(0xFF3A3328),
      strokeWidth: 2.2,
    );
    _addPolyline3D(
      items,
      f,
      [(xC, cy, h + 24), (xC, cy, h + 33), (xC, cy + 7, h + 27)],
      color: const Color(0xFF2B2620),
      widthWorld: 2.4,
      sortDepth: xDepth - 0.03,
      bias: 0.34,
      maxPx: 4,
    );
  }
  final apexDepth = f.cam.depthOf(cx, cy);
  _addSphere(
    items,
    f,
    cx,
    cy,
    apex.$3 + 3,
    6,
    const Color(0xFFD9B85C),
    sortDepth: apexDepth,
    bias: 1.5,
    rim: const Color(0xFF8A6A1E),
  );
  _addPolyline3D(
    items,
    f,
    [(cx, cy, topZ + 52), (cx, cy, topZ + 76)],
    color: const Color(0xFF3A4048),
    widthWorld: 2.4,
    sortDepth: apexDepth,
    bias: 1.6,
    maxPx: 4,
  );
}

// --- Roofs -----------------------------------------------------------------

void _addEaveFascia(
  List<_Item> items,
  _Frame f,
  _P3 a,
  _P3 b,
  Color color, {
  required bool visible,
}) {
  if (!visible) return;
  // Use the nearest end so this overhang always paints after the wall top
  // and never pops in and out behind a nearer wall chunk.
  final depth = math.min(f.cam.depthOf(a.$1, a.$2), f.cam.depthOf(b.$1, b.$2));
  _addWorldPoly(
    items,
    f,
    [a, b, (b.$1, b.$2, b.$3 - 7), (a.$1, a.$2, a.$3 - 7)],
    color,
    sortDepth: depth,
    bias: 0.06,
  );
}

void _addRoof(
  List<_Item> items,
  _Frame f,
  Rect rect,
  _BuildingSpec spec,
  int seed,
  double h, {
  Color? roofColor,
}) {
  final cam = f.cam;
  final roof = roofColor ?? spec.roof;
  final rise = spec.roofRise;
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  switch (spec.roofStyle) {
    case _RoofStyle.gableX:
      const e = 12.0;
      final xL = rect.left - e;
      final xR = rect.right + e;
      final yS = rect.bottom + e;
      final yN = rect.top - e;
      final ridgeZ = h + rise;
      final dark = _tone(spec.trim, -0.26);
      final southColor = _tone(roof, 0.10);
      final northColor = _tone(roof, -0.10);
      final southOk = _addRoofSlope(
        items,
        f,
        [(xR, yS, h), (xL, yS, h), (xL, cy, ridgeZ), (xR, cy, ridgeZ)],
        southColor,
        edge: _tone(roof, -0.28),
      );
      if (southOk != null) {
        for (var i = 1; i < 4; i++) {
          final t = i / 4;
          final z = h + (ridgeZ - h) * t;
          final y = yS + (cy - yS) * t;
          _addPolyline3D(
            items,
            f,
            [(xL + 2, y, z), (xR - 2, y, z)],
            color: const Color(0xFF10151E).withValues(alpha: 0.16),
            widthWorld: 1.6,
            sortDepth: cam.depthOf(cx, (yS + cy) / 2),
            bias: 0.02,
            minPx: 0.6,
          );
        }
      }
      _addRoofSlope(
        items,
        f,
        [(xL, yN, h), (xR, yN, h), (xR, cy, ridgeZ), (xL, cy, ridgeZ)],
        northColor,
        edge: _tone(roof, -0.28),
      );
      _addPolyline3D(
        items,
        f,
        [(xL, cy, ridgeZ), (xR, cy, ridgeZ)],
        color: _tone(roof, -0.36),
        widthWorld: 3.4,
        sortDepth: cam.depthOf(cx, cy) - 0.1,
        bias: 0.12,
      );
      // Gable end triangles on the east/west walls.
      final gableColor = _shaded(spec.wall, 0.78);
      if (cam.x < rect.left) {
        final d = cam.depthOf(rect.left, cy);
        _addWorldPoly(
          items,
          f,
          [
            (rect.left, rect.top, h),
            (rect.left, rect.bottom, h),
            (rect.left, cy, ridgeZ),
          ],
          gableColor,
          sortDepth: d,
          bias: 0.03,
        );
        final trimC = _tone(spec.trim, -0.06);
        _addPolyline3D(
          items,
          f,
          [
            (rect.left - 0.5, rect.top - 4, h + 4),
            (rect.left - 0.5, cy, ridgeZ + 4),
            (rect.left - 0.5, rect.bottom + 4, h + 4),
          ],
          color: trimC,
          widthWorld: 4,
          sortDepth: d,
          bias: 0.08,
        );
      }
      if (cam.x > rect.right) {
        final d = cam.depthOf(rect.right, cy);
        _addWorldPoly(
          items,
          f,
          [
            (rect.right, rect.top, h),
            (rect.right, rect.bottom, h),
            (rect.right, cy, ridgeZ),
          ],
          _shaded(spec.wall, 0.90),
          sortDepth: d,
          bias: 0.03,
        );
        _addPolyline3D(
          items,
          f,
          [
            (rect.right + 0.5, rect.top - 4, h + 4),
            (rect.right + 0.5, cy, ridgeZ + 4),
            (rect.right + 0.5, rect.bottom + 4, h + 4),
          ],
          color: _tone(spec.trim, -0.06),
          widthWorld: 4,
          sortDepth: d,
          bias: 0.08,
        );
      }
      // Eave fascias.
      _addEaveFascia(
        items,
        f,
        (xL, yS, h),
        (xR, yS, h),
        dark,
        visible: cam.y > rect.bottom,
      );
      _addEaveFascia(
        items,
        f,
        (xR, yN, h),
        (xL, yN, h),
        dark,
        visible: cam.y < rect.top,
      );

    case _RoofStyle.hip:
      const e = 12.0;
      final xL = rect.left - e;
      final xR = rect.right + e;
      final yS = rect.bottom + e;
      final yN = rect.top - e;
      final ridgeZ = h + rise;
      final inset = math.min(rect.width * 0.30, rise * 1.5 + 20);
      final rxL = rect.left + inset;
      final rxR = rect.right - inset;
      final dark = _tone(spec.trim, -0.26);
      _addRoofSlope(
        items,
        f,
        [(xR, yS, h), (xL, yS, h), (rxL, cy, ridgeZ), (rxR, cy, ridgeZ)],
        _tone(roof, 0.10),
        edge: _tone(roof, -0.28),
      );
      _addRoofSlope(
        items,
        f,
        [(xL, yN, h), (xR, yN, h), (rxR, cy, ridgeZ), (rxL, cy, ridgeZ)],
        _tone(roof, -0.10),
        edge: _tone(roof, -0.28),
      );
      _addRoofSlope(
        items,
        f,
        [(xL, yS, h), (xL, yN, h), (rxL, cy, ridgeZ)],
        _tone(roof, 0.0),
        edge: _tone(roof, -0.28),
      );
      _addRoofSlope(
        items,
        f,
        [(xR, yN, h), (xR, yS, h), (rxR, cy, ridgeZ)],
        _tone(roof, 0.04),
        edge: _tone(roof, -0.28),
      );
      _addPolyline3D(
        items,
        f,
        [(rxL, cy, ridgeZ), (rxR, cy, ridgeZ)],
        color: _tone(roof, -0.36),
        widthWorld: 3.4,
        sortDepth: cam.depthOf(cx, cy) - 0.1,
        bias: 0.12,
      );
      _addEaveFascia(
        items,
        f,
        (xL, yS, h),
        (xR, yS, h),
        dark,
        visible: cam.y > rect.bottom,
      );
      _addEaveFascia(
        items,
        f,
        (xR, yN, h),
        (xL, yN, h),
        dark,
        visible: cam.y < rect.top,
      );
      _addEaveFascia(
        items,
        f,
        (xL, yN, h),
        (xL, yS, h),
        dark,
        visible: cam.x < rect.left,
      );
      _addEaveFascia(
        items,
        f,
        (xR, yS, h),
        (xR, yN, h),
        dark,
        visible: cam.x > rect.right,
      );

    case _RoofStyle.flat:
      final trim = _shaded(spec.trim, 0.88);
      for (final face in _boxFaces(rect)) {
        if (!face.faces(cam)) continue;
        final mid = _faceBase(face, face.length / 2);
        final d = cam.depthOf(mid.$1, mid.$2);
        _addWallQuad(
          items,
          f,
          face,
          0,
          face.length,
          h,
          h + 9,
          trim,
          bias: 0.04,
          sortDepth: d,
        );
        _addWallQuad(
          items,
          f,
          face,
          0,
          face.length,
          h + 9,
          h + 12,
          _tone(spec.trim, 0.16),
          bias: 0.05,
          sortDepth: d,
        );
      }
  }
}

void _addChimney(
  List<_Item> items,
  _Frame f,
  Rect rect,
  _BuildingSpec spec,
  int seed,
  double h,
) {
  final cx = rect.left + rect.width * 0.25;
  final cy = rect.center.dy - rect.height * 0.17;
  final baseZ = h + spec.roofRise * 0.25;
  final topZ = h + spec.roofRise + 34;
  final brick = const Color(0xFF8D5343);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(cx, cy), width: 26, height: 24),
    baseZ,
    topZ,
    brick,
    finish: _WallFinish.brick,
    drawTop: topZ < f.cam.eyeZ,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(cx, cy), width: 34, height: 32),
    topZ,
    topZ + 7,
    _tone(spec.trim, 0.02),
    plinth: _tone(spec.trim, -0.24),
    plinthH: 3,
    drawTop: true,
  );
  if (topZ + 7 < f.cam.eyeZ) return;
  // A few drifting puffs of smoke.
  for (var i = 0; i < 4; i++) {
    final phase = ((f.time * 0.22 + i * 0.25 + seed * 0.013) % 1.0);
    final wx = cx + 4 + phase * 20 + math.sin(f.time * 1.2 + i * 1.7) * 4;
    final wy = cy - phase * 10;
    final wz = topZ + 14 + phase * 64;
    final r = 7 + phase * 15;
    final a = (1 - phase) * (1 - phase) * 0.38;
    final c = Colors.white.withValues(alpha: a);
    final depth = f.cam.depthOf(wx, wy);
    _addSphere(
      items,
      f,
      wx,
      wy,
      wz,
      r,
      c,
      sortDepth: depth - 2,
      bias: 1.4,
      highlight: 0.2,
    );
  }
}

void _addRoofUnits(
  List<_Item> items,
  _Frame f,
  Rect rect,
  _BuildingSpec spec,
  int seed,
  double h,
) {
  final r1 = _hash01(seed + 3);
  final r2 = _hash01(seed + 11);
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final acColor = const Color(0xFF9AA3A8);
  // Air conditioning / ventilation boxes.
  final a1 = Offset(
    rect.left + rect.width * (0.24 + r1 * 0.08),
    rect.top + rect.height * (0.28 + r2 * 0.06),
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: a1, width: 48, height: 36),
    h,
    h + 24,
    acColor,
    topColor: _tone(acColor, 0.2),
    plinth: _tone(acColor, -0.3),
    plinthH: 5,
  );
  final a2 = Offset(
    rect.left + rect.width * (0.66 + r2 * 0.06),
    rect.top + rect.height * (0.36 + r1 * 0.08),
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: a2, width: 34, height: 30),
    h,
    h + 18,
    _tone(acColor, -0.1),
    topColor: _tone(acColor, 0.16),
    cornice: _tone(acColor, 0.08),
    corniceH: 3,
  );
  // Vent pipe.
  final vp = Offset(cx + rect.width * 0.12, cy - rect.height * 0.16);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: vp, width: 10, height: 10),
    h,
    h + 30,
    const Color(0xFF737B82),
    drawTop: true,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: vp, width: 18, height: 18),
    h + 30,
    h + 35,
    const Color(0xFF8E989F),
    drawTop: true,
  );
}

void _addRooftopAntenna(List<_Item> items, _Frame f, Rect rect, double h) {
  final x = rect.left + rect.width * 0.72;
  final y = rect.center.dy - rect.height * 0.12;
  final top = h + 58;
  _addPolyline3D(
    items,
    f,
    [(x, y, h), (x, y, top)],
    color: const Color(0xFF3B434C),
    widthWorld: 2.6,
    sortDepth: f.cam.depthOf(x, y) - 0.05,
    bias: 0.1,
    maxPx: 5,
  );
  for (final z in [h + 36.0, h + 46.0]) {
    _addPolyline3D(
      items,
      f,
      [(x - 10, y, z), (x + 10, y, z)],
      color: const Color(0xFF3B434C),
      widthWorld: 2,
      sortDepth: f.cam.depthOf(x, y) - 0.05,
      bias: 0.1,
      maxPx: 4,
    );
  }
  _addSphere(
    items,
    f,
    x,
    y,
    top,
    2.6,
    f.period == DayPeriod.night
        ? const Color(0xFFFF5A4A)
        : const Color(0xFFB9C2C8),
    sortDepth: f.cam.depthOf(x, y) - 0.08,
    bias: 0.14,
  );
}

// --- Building assembly -----------------------------------------------------

void _addBuilding(List<_Item> items, _Frame f, BuildingBlock block) {
  final loc = block.location;
  final rect = Rect.fromLTWH(loc.x, loc.y, loc.w, loc.h);
  final radius = math.sqrt(loc.w * loc.w + loc.h * loc.h) * 0.5 + 60;
  if (!_inView(f, rect.center.dx, rect.center.dy, radius, maxDistance: 2300)) {
    return;
  }
  final spec = _specFor(loc.id, Color(loc.color));
  final seed = _idSeed(loc.id);
  final h = spec.height;

  for (final face in _boxFaces(rect)) {
    if (!face.faces(f.cam)) continue;
    final doorFace = loc.doorOnLeft
        ? face.nx < -0.5
        : (loc.doorOnTop ? face.ny < -0.5 : face.ny > 0.5);
    _addFacade(items, f, face, loc, spec, rect, seed, doorFace: doorFace);
  }
  _addRoof(items, f, rect, spec, seed, h);
  if (spec.chimney) {
    _addChimney(items, f, rect, spec, seed, h);
  }
  if (loc.id == 'school') {
    _addSchoolCupola(items, f, rect, spec, h);
  }
  if (spec.roofUnits) {
    _addRoofUnits(items, f, rect, spec, seed, h);
  }
  if (spec.roofStyle == _RoofStyle.flat &&
      const {
        'police',
        'mall',
        'hotel',
        'computer',
        'hospital',
      }.contains(loc.id)) {
    _addRooftopAntenna(items, f, rect, h);
  }
}
