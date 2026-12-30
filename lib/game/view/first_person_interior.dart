part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Building interiors: 3D room shell, windows, doorway and procedural furniture
// ---------------------------------------------------------------------------

/// Height of a furniture block in the first-person room. Used to decide
/// whether a prop lies flat on the floor (rugs/mats) and as a baseline for
/// the floating interaction marker.
double _propHeight(InteriorProp p) {
  final label = '${p.label ?? ''} ${p.interactLabel ?? ''}'.toUpperCase();
  if (label.contains('RUG') || label.contains('MAT')) return 2;
  if (label.contains('WRENCH') || label.contains('MISPLACED BOOK')) return 6;
  if (label.contains('TREE')) return 96;
  if (label.contains('TELESCOPE')) return 68;
  if (label.contains('BED')) return 46;
  if (label.contains('SOFA') ||
      label.contains('COUCH') ||
      label.contains('BENCH') ||
      label.contains('PEW') ||
      label.contains('CHAIR') ||
      label.contains('STOOL')) {
    return 30;
  }
  if (label.contains('TABLE') ||
      label.contains('DESK') ||
      label.contains('COUNTER') ||
      label.contains('WORKBENCH') ||
      label.contains('TV')) {
    return 34;
  }
  if (label.contains('KITCHEN')) return 72;
  if (label.contains('CLOTHING RACK') || label.contains('FASHION')) return 80;
  if (label.contains('PRODUCE')) return 58;
  if (label.contains('TACKLE')) return 84;
  if (label.contains('RADIO')) return 72;
  if (label.contains('TIP JAR')) return 50;
  if (label.contains('CLUB CARD')) return 58;
  if (label.contains('CLOSET') ||
      label.contains('FRIDGE') ||
      label.contains('SHELF') ||
      label.contains('BOOKCASE') ||
      label.contains('CABINET') ||
      label.contains('WARDROBE') ||
      label.contains('MACHINE') ||
      label.contains('WASHER') ||
      label.contains('DRYER') ||
      label.contains('VENDING') ||
      label.contains('STOVE') ||
      label.contains('GADGETS')) {
    return 84;
  }
  return 34;
}

/// Door assembly rectangle (in pixels) inside each building's front facade
/// picture `assets/images/facades/<id>_front.png`. The interior exit door
/// uses this crop so it has the same colour and design as the outside door.
const Map<String, (double, double, double, double)> _facadeDoorRects = {
  'home': (631, 215, 759, 508),
  'repair': (664, 291, 782, 529),
  'bookstore': (612, 424, 769, 609),
  'supermarket': (613, 321, 820, 556),
  'pizzahut': (636, 349, 827, 612),
  'hospital': (575, 380, 730, 515),
  'restaurant': (592, 307, 755, 590),
  'laundry': (635, 305, 823, 562),
  'school': (700, 435, 812, 578),
  'church': (632, 397, 848, 626),
  'workplace': (686, 323, 872, 610),
  'bank': (688, 272, 842, 608),
  'mall': (649, 452, 824, 566),
  'police': (560, 419, 722, 572),
  'computer': (618, 435, 774, 611),
  'hotel': (645, 458, 817, 636),
};

/// Paints the building exit as a closed door in the doorway opening. Every
/// interior keeps its exit shut; tapping the door or pushing into it asks
/// the player to confirm before leaving.
void _addClosedDoor(
  List<_Item> items,
  _Frame f,
  _Face front,
  InteriorLayout layout,
  InteriorTheme theme,
  double cx,
  double doorHalf,
  double doorH,
  double frontFog,
) {
  final shade = _faceShade(front);
  final xL = cx - doorHalf;
  final xR = cx + doorHalf;
  // Use the painted outside door when its facade picture is ready, so the
  // exit looks exactly like the building entrance seen from the street.
  final facade = _assetImage('facades/${layout.id}_front.png');
  final rect = _facadeDoorRects[layout.id];
  if (facade != null &&
      rect != null &&
      facade.width > 0 &&
      facade.height > 0 &&
      front.length > 0.001) {
    final (px0, py0, px1, py1) = rect;
    final u0 = (px0 / facade.width).clamp(0.0, 1.0).toDouble();
    final u1 = (px1 / facade.width).clamp(0.0, 1.0).toDouble();
    final v0 = (py0 / facade.height).clamp(0.0, 1.0).toDouble();
    final v1 = (py1 / facade.height).clamp(0.0, 1.0).toDouble();
    final cam = f.cam;
    final ux = (front.bx - front.ax) / front.length;
    final uy = (front.by - front.ay) / front.length;
    double wx(double u) => front.ax + ux * u;
    double wy(double u) => front.ay + uy * u;
    final vs = [
      cam.toCam(wx(xL), wy(xL), 0),
      cam.toCam(wx(xR), wy(xR), 0),
      cam.toCam(wx(xR), wy(xR), doorH),
      cam.toCam(wx(xL), wy(xL), doorH),
    ];
    // Looking at the front wall from inside flips left and right, so mirror
    // the crop: the door keeps the same look as it has from the street.
    final uvs = [
      Offset(u1, v1),
      Offset(u0, v1),
      Offset(u0, v0),
      Offset(u1, v0),
    ];
    final darken = ((1 - shade) * 1.15).clamp(0.0, 0.4).toDouble();
    if (_addTexturedQuad(
      items,
      f,
      vs,
      uvs,
      facade,
      darken: darken,
      sortDepth: frontFog,
      depthBias: 0.03,
    )) {
      return;
    }
  }
  final trim = Color(layout.trimColor);
  final wood = _mix(
    _mix(trim, const Color(0xFF6E4B2E), 0.55),
    const Color(0xFF3A2616),
    0.25,
  );
  final leaf = _shaded(wood, shade);
  final leafLight = _shaded(_mix(wood, Colors.white, 0.10), shade);
  final leafDark = _shaded(_mix(wood, Colors.black, 0.28), shade);
  void q(double u0, double u1, double z0, double z1, Color c, double bias) {
    _addWallQuad(
      items,
      f,
      front,
      u0,
      u1,
      z0,
      z1,
      c,
      bias: bias,
      sortDepth: frontFog,
      fogDepth: frontFog,
    );
  }

  // Door leaf fills the opening.
  q(xL, xR, 0, doorH, leaf, 0.03);
  // Dark gaps at the edges so the leaf reads apart from the casing.
  q(xL, xL + 2.2, 0, doorH, leafDark, 0.031);
  q(xR - 2.2, xR, 0, doorH, leafDark, 0.031);
  q(xL, xR, doorH - 2.2, doorH, leafDark, 0.031);
  q(xL, xR, 0, 3.0, leafDark, 0.031);

  // Recessed panels: two low, two mid, one tall upper panel.
  final u0 = xL + 4.5;
  final u1 = xR - 4.5;
  final uw = u1 - u0;
  final panels = <(double, double, double, double)>[
    (0.0, 0.46, 5.0, 21.0),
    (0.54, 1.0, 5.0, 21.0),
    (0.0, 0.46, 24.0, 47.0),
    (0.54, 1.0, 24.0, 47.0),
    (0.0, 1.0, 50.5, 82.5),
  ];
  for (final p in panels) {
    final a = u0 + uw * p.$1;
    final b = u0 + uw * p.$2;
    final c = p.$3;
    final d = p.$4;
    q(a, b, c, d, leafDark, 0.033);
    q(a + 1.6, b - 1.6, c + 1.6, d - 1.6, leaf, 0.034);
    q(a + 1.6, b - 1.6, c + 1.6, d - 4.4, leafLight, 0.035);
  }

  // Brass backplate and lever handle on the right side.
  final hx = xR - 11.0;
  final brass = _shaded(const Color(0xFFC9A24B), shade);
  final brassDark = _shaded(const Color(0xFF8A6A2C), shade);
  q(hx - 3.0, hx + 3.0, 36.0, 49.0, brassDark, 0.045);
  q(hx - 8.5, hx + 2.4, 42.0, 45.2, brass, 0.048);
  q(hx - 2.2, hx + 2.2, 39.8, 44.2, brass, 0.05);
}

/// The town lot that the room [id] belongs to, or null when there is none.
LocationModel? _doorwayTownLocation(String id) {
  for (final l in buildTownLocations()) {
    if (l.id == id) return l;
  }
  return null;
}

/// Paints the real town view through the open exit gate. The outdoor
/// first-person renderer runs with a camera at the player's eye mapped
/// into town coordinates and clipped to the gate opening. The player sees
/// the actual street or park outside this lot (paths, rides, people and
/// traffic) instead of a flat sky, and the view shifts with the player's
/// position and look direction.
void _paintLiveGate(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  TownWorld town,
) {
  final loc = _doorwayTownLocation(layout.id);
  if (loc == null) return;
  const thick = InteriorWorld.wallThickness;
  final cx = layout.width / 2;
  final wallY = layout.height - thick;
  const doorH = 88.0;
  final doorHalf = layout.doorWidth / 2;
  // Only paint when the room's exit side faces the camera.
  final front = _Face(0, wallY, layout.width, wallY, 0, -1);
  if (!front.faces(f.cam)) return;
  final vs = [
    f.cam.toCam(cx - doorHalf, wallY, 0),
    f.cam.toCam(cx + doorHalf, wallY, 0),
    f.cam.toCam(cx + doorHalf, wallY, doorH),
    f.cam.toCam(cx - doorHalf, wallY, doorH),
  ];
  final pts = _projectPoly(f.cam, vs);
  if (pts == null || !_onScreen(pts, f.screen)) return;
  // Map the interior eye onto the town around this lot's real door: the
  // room's outer front wall sits on the door line, and the room's outward
  // (+y) direction points to the outside.
  final ox = loc.doorOutX;
  final oy = loc.doorOutY;
  final bx = oy;
  final by = -ox;
  final eye = f.cam;
  // Scale the room onto the real lot footprint and keep the outdoor camera
  // in the back part of the lot. Without this the camera lands right in the
  // outside area, and people and cars passing by sit on the lens and look
  // huge through the gate.
  final sx = loc.w / layout.width;
  final sy = loc.h / layout.height;
  final dx =
      ((eye.x - cx) * sx).clamp(-loc.w * 0.35, loc.w * 0.35).toDouble();
  final dy = ((eye.y - layout.height) * sy)
      .clamp(-loc.h.toDouble(), -loc.h * 0.45)
      .toDouble();
  final tx = loc.doorX + ox * dy + bx * dx;
  final ty = loc.doorY + oy * dy + by * dx;
  final tfx = ox * eye.fy + bx * eye.fx;
  final tfy = oy * eye.fy + by * eye.fx;
  final tyaw = math.atan2(tfx, -tfy);
  final townCam = _Cam(
    x: tx,
    y: ty,
    yaw: tyaw,
    pitch: eye.pitch,
    focal: eye.focal,
    cx: eye.cx,
    horizon: eye.horizon,
    eyeZ: eye.eyeZ,
  );
  final townFrame = _Frame(
    cam: townCam,
    screen: f.screen,
    time: f.time,
    period: f.period,
    weather: f.weather,
  );
  canvas.save();
  canvas.clipPath(Path()..addPolygon(pts, true));
  _renderTown(canvas, townFrame, town, skipLocationId: layout.id);
  canvas.restore();
}

void _renderInterior(
  Canvas canvas,
  _Frame f,
  InteriorWorld world, {
  HelperNpc? helper,
  TownWorld? town,
}) {
  final layout = world.layout;
  final theme = interiorThemeFor(layout.id);
  final w = f.screen.width;
  final h = f.screen.height;
  final horizonY = f.horizonY;

  // Open-air lots (park, plaza, beach, fishing, amusement) are painted as
  // outdoor scenes: sky above the horizon, ground below, and no ceiling or
  // outer walls. Closed buildings keep the painted ceiling and walls.
  final openAir = _isOpenLot(layout.id);
  if (openAir) {
    _paintSky(canvas, f, stars: true);
  } else {
    // Interior mood: distance haze uses the room's own colour instead of
    // the outdoor sky so far walls melt into a warm/cool wash.
    f.interiorHaze = theme.haze;
    f.fogScale = 1.1;
    final wall = Color(layout.wallColor);
    final ceilingTop = Color.lerp(wall, const Color(0xFF14100E), 0.48)!;
    final ceilingLow = Color.lerp(wall, const Color(0xFF14100E), 0.26)!;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = ceilingTop);
    final ceilBottom = horizonY.clamp(0.0, h);
    if (ceilBottom > 0) {
      final skyRect = Rect.fromLTWH(0, 0, w, ceilBottom);
      canvas.drawRect(
        skyRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ceilingTop, ceilingLow],
          ).createShader(skyRect),
      );
    }
  }
  final groundTop = horizonY.clamp(0.0, h);
  if (groundTop < h) {
    canvas.drawRect(
      Rect.fromLTWH(0, groundTop, w, h - groundTop),
      Paint()..color = Color(layout.floorColor),
    );
    _paintInteriorFloorPattern(canvas, f, layout);
    // Subtle darkening toward the horizon for depth.
    if (horizonY > 0 && horizonY < h) {
      final shadeRect = Rect.fromLTWH(0, groundTop, w, (h - groundTop) * 0.35);
      canvas.drawRect(
        shadeRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.18),
              Colors.black.withValues(alpha: 0),
            ],
          ).createShader(shadeRect),
      );
    }
  }

  _paintGroundLayers(canvas, f, _interiorGroundSpecs(layout));
  _paintInteriorRugPattern(canvas, f, layout);
  _paintInteriorGroundLighting(canvas, f, layout, theme);

  final items = <_Item>[];
  if (openAir) {
    _addOpenLotPerimeter(items, f, layout);
    // The live-gate lots keep a real front wall around their open exit gate
    // so the sides of the gate do not float in empty sky.
    if (liveGateLotIds.contains(layout.id)) {
      _addFrontWall(items, f, layout, theme, closedDoor: false);
    }
    if (layout.id == 'amusement') {
      _addAmusementParkInterior(items, f, layout);
    }
  } else {
    _addInteriorWalls(items, f, layout, theme);
  }

  for (final prop in layout.props) {
    _addInteriorProp(items, f, prop);
  }
  for (final npc in world.npcBlocks) {
    _addInteriorNpc(items, f, npc);
  }
  if (helper != null) _addHelper(items, f, helper);
  _addInteriorAtmosphere(items, f, layout, theme);
  _addInteriorHeroes(items, f, layout, theme);
  _addDoorMarkers(items, f, layout);

  // The open-air exit gate shows the live town outside, behind the room
  // objects, so it paints first.
  final liveGate =
      openAir &&
      town != null &&
      liveGateLotIds.contains(layout.id) &&
      _doorwayTownLocation(layout.id) != null;
  if (liveGate) _paintLiveGate(canvas, f, layout, town);
  _paintItems(canvas, items);
  _paintInteriorOverlay(canvas, f, layout, theme, openAir: openAir);
}

List<_Panel> _windowPanels(InteriorLayout layout, _Frame f) {
  final panels = <_Panel>[];
  final lit = f.windowsLit;
  final theme = interiorThemeFor(layout.id);
  const frame = Color(0xFF5A4636);
  final frameLight = _mix(frame, Colors.white, 0.26);
  final glass = lit ? const Color(0xFF1D2748) : const Color(0xFFB9DCF2);
  final glassLow = lit ? const Color(0xFF2A3762) : const Color(0xFFD8EDFB);
  final wall = Color(layout.wallColor);
  final drape = _mix(wall, const Color(0xFFF4EADF), 0.62);
  final drapeShade = _mix(drape, const Color(0xFF6B5B4C), 0.28);
  final wMax = layout.width - 20;
  for (final win in layout.windows) {
    final x0 = win.x.clamp(20.0, wMax - 40).toDouble();
    final x1 = (win.x + win.width).clamp(x0 + 60.0, wMax).toDouble();
    final ww = x1 - x0;
    const z = 62.0;
    const h = 62.0;
    // Stone sill just under the casing.
    panels.add(
      _Panel(
        u: x0 - 14,
        z: z - 6,
        w: ww + 28,
        h: 7,
        color: frameLight,
        bias: 0.05,
      ),
    );
    // Wooden casing.
    panels.add(
      _Panel(
        u: x0 - 6,
        z: z - 6,
        w: ww + 12,
        h: h + 12,
        color: frame,
        bias: 0.06,
      ),
    );
    if (theme.stainedGlass) {
      // Leaded stained glass: jewel panes in a grid with dark cames.
      const jewel = [
        Color(0xFFB84A6A),
        Color(0xFFE0B84A),
        Color(0xFF5D74C4),
        Color(0xFF4FA890),
        Color(0xFF8A5BB8),
        Color(0xFFD97B4A),
      ];
      const cols = 3;
      const rows = 3;
      final pw = ww / cols;
      final ph = h / rows;
      final idx = (win.x.round() ~/ 17) % jewel.length;
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final baseC = jewel[(idx + r * 2 + c) % jewel.length];
          final pc = lit
              ? _mix(baseC, const Color(0xFF141B36), 0.45)
              : _mix(baseC, Colors.white, 0.16 + ((r + c) % 3) * 0.07);
          panels.add(
            _Panel(
              u: x0 + c * pw + 1,
              z: z + r * ph + 1,
              w: pw - 2,
              h: ph - 2,
              color: pc,
              bias: 0.09 + r * 0.001,
            ),
          );
        }
      }
      // Soft highlight across the upper panes.
      panels.add(
        _Panel(
          u: x0 + 3,
          z: z + h * 0.56,
          w: ww * 0.16,
          h: h * 0.34,
          color: Colors.white.withValues(alpha: lit ? 0.07 : 0.18),
          bias: 0.102,
        ),
      );
      for (var c = 1; c < cols; c++) {
        panels.add(
          _Panel(
            u: x0 + c * pw - 1.5,
            z: z,
            w: 3,
            h: h,
            color: frame,
            bias: 0.105,
          ),
        );
      }
      for (var r = 1; r < rows; r++) {
        panels.add(
          _Panel(
            u: x0,
            z: z + r * ph - 1.5,
            w: ww,
            h: 3,
            color: frame,
            bias: 0.106,
          ),
        );
      }
      panels.add(
        _Panel(u: x0 + ww / 2 - 2, z: z, w: 4, h: h, color: frame, bias: 0.11),
      );
      panels.add(
        _Panel(u: x0, z: z + h / 2 - 2, w: ww, h: 4, color: frame, bias: 0.111),
      );
    } else {
      // Glass panes (slightly lighter lower half reads as reflected sky).
      panels.add(_Panel(u: x0, z: z, w: ww, h: h, color: glass, bias: 0.09));
      panels.add(
        _Panel(
          u: x0,
          z: z + h * 0.56,
          w: ww,
          h: h * 0.44,
          color: glassLow,
          bias: 0.10,
        ),
      );
      // Mullions.
      panels.add(
        _Panel(u: x0 + ww / 2 - 2, z: z, w: 4, h: h, color: frame, bias: 0.11),
      );
      panels.add(
        _Panel(u: x0, z: z + h / 2 - 2, w: ww, h: 4, color: frame, bias: 0.11),
      );
      // Slanted reflection streaks on the upper-left pane.
      for (final k in [0.10, 0.17]) {
        panels.add(
          _Panel(
            u: x0 + ww * k,
            z: z + h * 0.58,
            w: ww * 0.045,
            h: h * 0.34,
            color: Colors.white.withValues(alpha: k < 0.15 ? 0.22 : 0.14),
            bias: 0.12,
          ),
        );
      }
    }
    // Light lip along the top of the casing.
    panels.add(
      _Panel(
        u: x0 - 6,
        z: z + h + 2,
        w: ww + 12,
        h: 4,
        color: frameLight,
        bias: 0.12,
      ),
    );
    if (win.curtains) {
      final cw = 20.0;
      final lx = math.max(4.0, x0 - 28);
      final rx = math.min(layout.width - 4 - cw, x1 + 8);
      for (final cx in [lx, rx]) {
        panels.add(
          _Panel(u: cx, z: 46, w: cw, h: 88, color: drape, bias: 0.07),
        );
        panels.add(
          _Panel(u: cx + 6, z: 46, w: 4, h: 88, color: drapeShade, bias: 0.075),
        );
        panels.add(
          _Panel(
            u: cx + 13,
            z: 46,
            w: 3,
            h: 88,
            color: drapeShade,
            bias: 0.075,
          ),
        );
      }
      // Curtain rod with finials.
      panels.add(
        _Panel(
          u: lx - 6,
          z: 134,
          w: (rx + cw + 6) - (lx - 6),
          h: 5,
          color: frame,
          bias: 0.13,
        ),
      );
      panels.add(
        _Panel(u: lx - 10, z: 131, w: 8, h: 11, color: frameLight, bias: 0.14),
      );
      panels.add(
        _Panel(
          u: rx + cw + 2,
          z: 131,
          w: 8,
          h: 11,
          color: frameLight,
          bias: 0.14,
        ),
      );
    }
  }
  return panels;
}

void _addInteriorWalls(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout, [
  InteriorTheme? themeOverride,
]) {
  const thick = InteriorWorld.wallThickness;
  final theme = themeOverride ?? interiorThemeFor(layout.id);
  final finish = _wallFinishForTheme(theme);
  final w = layout.width;
  final h = layout.height;
  final wd = w.toDouble();
  final hd = h.toDouble();
  final wall = Color(layout.wallColor);
  final trim = Color(layout.trimColor);
  final cornice = Color.lerp(trim, Colors.white, 0.4)!;
  final chairRail = _mix(trim, Colors.white, 0.28);
  final cam = f.cam;

  // Back wall (top of the map): inner face at y = thick, facing the room.
  final back = _Face(0, thick, w, thick, 0, 1);
  if (back.faces(cam)) {
    _addWall3(
      items,
      f,
      back,
      0,
      _roomWallHeight,
      wall,
      cornice: cornice,
      corniceH: 8,
      plinth: trim,
      plinthH: 14,
      finish: finish,
      chunk: 64,
      panels: [
        ..._interiorWallPanels(
          wall: 'back',
          len: wd,
          layout: layout,
          theme: theme,
          wallColor: wall,
          trim: trim,
        ),
        ..._windowPanels(layout, f),
        _Panel(u: 0, z: 50, w: wd, h: 5, color: chairRail, bias: 0.03),
      ],
    );
  }
  // Left wall: inner face at x = thick, facing east.
  final left = _Face(thick, 0, thick, h, 1, 0);
  if (left.faces(cam)) {
    _addWall3(
      items,
      f,
      left,
      0,
      _roomWallHeight,
      wall,
      cornice: cornice,
      corniceH: 8,
      plinth: trim,
      plinthH: 14,
      finish: finish,
      chunk: 64,
      panels: [
        ..._interiorWallPanels(
          wall: 'left',
          len: hd,
          layout: layout,
          theme: theme,
          wallColor: wall,
          trim: trim,
        ),
        _Panel(u: 0, z: 50, w: hd, h: 5, color: chairRail, bias: 0.03),
      ],
    );
  }
  // Right wall: inner face at x = w - thick, facing west.
  final right = _Face(w - thick, 0, w - thick, h, -1, 0);
  if (right.faces(cam)) {
    _addWall3(
      items,
      f,
      right,
      0,
      _roomWallHeight,
      wall,
      cornice: cornice,
      corniceH: 8,
      plinth: trim,
      plinthH: 14,
      finish: finish,
      chunk: 64,
      panels: [
        ..._interiorWallPanels(
          wall: 'right',
          len: hd,
          layout: layout,
          theme: theme,
          wallColor: wall,
          trim: trim,
        ),
        _Panel(u: 0, z: 50, w: hd, h: 5, color: chairRail, bias: 0.03),
      ],
    );
  }
  // Front (bottom) wall with the doorway gap.
  _addFrontWall(items, f, layout, theme);

  // Partition walls inside the room.
  final partition = _mix(wall, Colors.black, 0.06);
  for (final spec in layout.walls) {
    final rect = Rect.fromLTWH(spec.x, spec.y, spec.w, spec.h);
    // Low floor dividers: at full wall height these partitions filled the
    // view from the doorway in shops whose entrance faces one, hiding every
    // piece of furniture behind them. Even at waist height they still hid
    // 40-unit counters and chairs, so they stay a low curb that marks the
    // blocked line while keeping the whole room visible.
    _addRectBlock(
      items,
      f,
      rect,
      0,
      22,
      partition,
      cornice: cornice,
      corniceH: 3,
      plinth: trim,
      plinthH: 6,
    );
  }

  _addInteriorWallDecor3D(items, f, layout, theme);
}

/// Front (exit) wall with the doorway opening. Closed buildings fill the
/// doorway with a closed door; open-air live-gate lots leave the opening
/// clear so the live town shows through the gate.
void _addFrontWall(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme, {
  bool closedDoor = true,
}) {
  const thick = InteriorWorld.wallThickness;
  final finish = _wallFinishForTheme(theme);
  final w = layout.width;
  final h = layout.height;
  final wd = w.toDouble();
  final wall = Color(layout.wallColor);
  final trim = Color(layout.trimColor);
  final cornice = Color.lerp(trim, Colors.white, 0.4)!;
  final chairRail = _mix(trim, Colors.white, 0.28);
  final doorHalf = layout.doorWidth / 2;
  final cx = w / 2;
  final cam = f.cam;
  final front = _Face(0, h - thick, w, h - thick, 0, -1);
  if (front.faces(cam)) {
    const doorH = 88.0;
    final frontShade = _faceShade(front);
    final frontFog = cam.depthOf(cx, h - thick);
    final frontDecor = _interiorWallPanels(
      wall: 'front',
      len: wd,
      layout: layout,
      theme: theme,
      wallColor: wall,
      trim: trim,
    );
    final rail = _Panel(u: 0, z: 50, w: wd, h: 5, color: chairRail, bias: 0.03);
    final leftSpans = _addWall3(
      items,
      f,
      front,
      0,
      _roomWallHeight,
      wall,
      cornice: cornice,
      corniceH: 8,
      plinth: trim,
      plinthH: 14,
      finish: finish,
      chunk: 64,
      uEnd: (cx - doorHalf).toDouble(),
      panels: [...frontDecor, rail],
    );
    final rightSpans = _addWall3(
      items,
      f,
      front,
      0,
      _roomWallHeight,
      wall,
      cornice: cornice,
      corniceH: 8,
      plinth: trim,
      plinthH: 14,
      finish: finish,
      chunk: 64,
      uStart: (cx + doorHalf).toDouble(),
      panels: [...frontDecor, rail],
    );
    // Chunk depth under a doorway trim strip so it stays attached to the
    // wall chunk it covers from every viewing angle.
    double chunkDepthAt(List<(double, double, double)> spans, double u) {
      for (final s in spans) {
        if (u >= s.$1 - 0.5 && u <= s.$2 + 0.5) return s.$3;
      }
      return frontFog;
    }

    // Lintel above the doorway.
    _addWallQuad(
      items,
      f,
      front,
      cx - doorHalf,
      cx + doorHalf,
      doorH,
      _roomWallHeight,
      _shaded(wall, frontShade),
      sortDepth: frontFog,
      fogDepth: frontFog,
    );
    // Door casing.
    final trimShaded = _shaded(trim, frontShade);
    _addWallQuad(
      items,
      f,
      front,
      cx - doorHalf - 6,
      cx - doorHalf,
      0,
      doorH + 6,
      trimShaded,
      bias: 0.06,
      sortDepth: chunkDepthAt(leftSpans, cx - doorHalf - 3),
      fogDepth: frontFog,
    );
    _addWallQuad(
      items,
      f,
      front,
      cx + doorHalf,
      cx + doorHalf + 6,
      0,
      doorH + 6,
      trimShaded,
      bias: 0.06,
      sortDepth: chunkDepthAt(rightSpans, cx + doorHalf + 3),
      fogDepth: frontFog,
    );
    _addWallQuad(
      items,
      f,
      front,
      cx - doorHalf - 6,
      cx + doorHalf + 6,
      doorH,
      doorH + 6,
      trimShaded,
      bias: 0.06,
      sortDepth: frontFog,
      fogDepth: frontFog,
    );
    // Closed buildings keep the exit shut: a closed door fills the doorway
    // opening. Open-air live-gate lots leave it clear for the live view.
    if (closedDoor) {
      _addClosedDoor(
        items,
        f,
        front,
        layout,
        theme,
        cx,
        doorHalf,
        doorH,
        frontFog,
      );
    }
  }
}

/// Footprint of a furniture block in the first-person room: the top-down
/// layouts draw furniture as large floor-plan tiles, so shrinking oversized
/// footprints around their centre keeps walkways open while collision and
/// interaction still use the full rect.
Rect _propVisualRect(InteriorProp prop) {
  final longest = math.max(prop.w, prop.h);
  final k = longest > 190 ? 190 / longest : 1.0;
  final vw = prop.w * k;
  final vh = prop.h * k;
  final cx = prop.x + prop.w / 2;
  final cy = prop.y + prop.h / 2;
  return Rect.fromCenter(center: Offset(cx, cy), width: vw, height: vh);
}

int _propSeed(InteriorProp p) =>
    (p.x * 7 + p.y * 13 + (p.label ?? '').length * 31 + p.color).toInt() &
    0x7fffffff;

Rect _insetRect(Rect r, double dx, double dy) =>
    Rect.fromLTRB(r.left + dx, r.top + dy, r.right - dx, r.bottom - dy);

/// Adds the underside of a horizontal slab seen from below (canopies, upper
/// cabinets, awnings) so boxes overhead read as solid volumes.
void _addUnderside(
  List<_Item> items,
  _Frame f,
  Rect r,
  double z,
  Color color, {
  double bias = 0.03,
}) {
  if (f.cam.eyeZ >= z - 0.5) return;
  _addWorldPoly(
    items,
    f,
    [
      (r.left, r.top, z),
      (r.left, r.bottom, z),
      (r.right, r.bottom, z),
      (r.right, r.top, z),
    ],
    color,
    bias: bias,
  );
}

/// Draws a prop as a procedural 3D model built from its footprint.
/// Every interior prop uses real geometry (boxes, cylinders, spheres, panels)
/// instead of painted sprite images, so furniture reads as solid objects from
/// every angle in the first-person view.
void _addInteriorProp(List<_Item> items, _Frame f, InteriorProp prop) {
  final height = _propHeight(prop);
  if (height <= 4) return;
  final rect = _propVisualRect(prop);
  if (_rectDistance(f.cam, rect) > 1700) return;
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final label = '${prop.label ?? ''} ${prop.interactLabel ?? ''}'.toUpperCase();
  final body = Color(prop.color);
  final top = _buildInteriorProp(items, f, prop, rect, label, body);
  final markerZ = math.max(height, top) + 24;
  _addMarker(items, f, cx, cy, markerZ);
  final text = prop.label;
  if (text != null && text.isNotEmpty) {
    _addLabel(
      items,
      f,
      cx,
      cy,
      markerZ + 20,
      text,
      worldHeight: 9.5,
      minPx: 8,
      maxPx: 13,
    );
  }
}

void _addInteriorNpc(List<_Item> items, _Frame f, InteriorNpcBlock npc) {
  final variant = npc.npc.name.codeUnits.fold<int>(0, (a, b) => a + b) % 5;
  _addFigure(
    items,
    f,
    x: npc.position.x,
    y: npc.position.y,
    height: InteriorNpcBlock.kHeight,
    phase: npc.walkPhase,
    stride: npc.walkStride,
    facing: npc.lookFacing,
    dirX: npc.lookDirX,
    dirY: npc.lookDirY,
    idle: npc.idlePhase,
    flashlight: npc.flashlight,
    shirt: Color(npc.npc.shirt),
    skin: Color(npc.npc.skin),
    hair: Color(npc.npc.hair),
    shorts: const Color(0xFF5B6E8C),
    variant: variant,
  );
  _addLabel(
    items,
    f,
    npc.position.x,
    npc.position.y,
    InteriorNpcBlock.kHeight + 12,
    npc.npc.name,
    minPx: 8,
    maxPx: 12,
    worldHeight: 10,
  );
}

void _addDoorMarkers(List<_Item> items, _Frame f, InteriorLayout layout) {
  final thick = InteriorWorld.wallThickness;
  final cx = layout.width / 2;
  final y = layout.height - thick;
  // Open-air lots have no wall behind the exit, so its marker and label sit
  // low over the exit mat instead of floating at doorway height in the sky.
  // The live-gate lots have a front wall, so they use the wall height.
  final lowMarker = _isOpenLot(layout.id) && !liveGateLotIds.contains(layout.id);
  _addMarker(items, f, cx, y, lowMarker ? 26 : 100);
  _addLabel(
    items,
    f,
    cx,
    y,
    lowMarker ? 46 : 122,
    'EXIT',
    color: const Color(0xFFE7FFF0),
    background: const Color(0xB31E5B3D),
    maxDistance: 1500,
    worldHeight: 10.5,
    minPx: 8,
    maxPx: 14,
  );
}

/// Low hedge/curb around an open-air lot. The lot's outer boundary is solid
/// in the world, so it needs a visible edge; the doorway stays open.
void _addOpenLotPerimeter(List<_Item> items, _Frame f, InteriorLayout layout) {
  const thick = InteriorWorld.wallThickness;
  final w = layout.width;
  final h = layout.height;
  final wall = Color(layout.wallColor);
  final body = _mix(wall, Colors.black, 0.18);
  final top = _mix(wall, Colors.white, 0.16);
  final trim = Color(layout.trimColor);
  void block(Rect r) {
    if (r.width <= 0 || r.height <= 0) return;
    _addRectBlock(
      items,
      f,
      r,
      0,
      24,
      body,
      topColor: top,
      cornice: trim,
      corniceH: 3,
      plinth: _mix(body, Colors.black, 0.25),
      plinthH: 6,
    );
  }

  block(Rect.fromLTWH(0, 0, w, thick));
  block(Rect.fromLTWH(0, 0, thick, h));
  block(Rect.fromLTWH(w - thick, 0, thick, h));
  if (liveGateLotIds.contains(layout.id)) return;
  final cx = w / 2;
  final doorHalf = layout.doorWidth / 2;
  block(Rect.fromLTRB(0, h - thick, cx - doorHalf, h));
  block(Rect.fromLTRB(cx + doorHalf, h - thick, w, h));
}

/// Dispatches an interior prop to its procedural 3D furniture builder and
/// returns the height of the highest built part (for marker/label placement).
double _buildInteriorProp(
  List<_Item> items,
  _Frame f,
  InteriorProp prop,
  Rect rect,
  String label,
  Color body,
) {
  // Small helpers for the keyword groups.
  bool has(List<String> keys) => keys.any(label.contains);

  if (prop.telescope) {
    return _addHomeTelescope(items, f, rect);
  }
  if (prop.art == 'home_closet.png') {
    return _addHomeCloset(items, f, rect);
  }
  if (prop.art == 'home_sofa.png') {
    return _addHomeSofa(items, f, rect);
  }
  if (prop.art == 'home_tv.png') {
    return _addHomeTv(items, f, rect);
  }
  if (prop.art == 'home_kitchen.png') {
    return _addHomeKitchen(items, f, rect);
  }
  if (prop.art == 'home_table.png') {
    return _addHomeTable(items, f, rect);
  }
  if (has(const ['WATER COOLER'])) {
    return _addInteriorWaterCooler(items, f, rect, body);
  }
  if (has(const ['POND', 'FOUNTAIN', 'SHORE', 'WATER'])) {
    return _addInteriorWaterFeature(items, f, rect, body, label, prop);
  }
  if (has(const ['PLANT', 'TREE'])) {
    return _addInteriorPlant(items, f, rect, body, label, prop);
  }
  if (has(const ['SHOP CAT'])) {
    return _addInteriorCat(items, f, rect, body);
  }
  if (has(const ['SURF BOARD'])) {
    return _addInteriorSurfboard(items, f, rect, body);
  }
  if (has(const ['UMBRELLA'])) {
    return _addInteriorUmbrella(items, f, rect, body);
  }
  if (has(const ['QUEUE'])) {
    return _addInteriorQueue(items, f, rect, body);
  }
  if (label.contains('PIER') && !label.contains('BENCH')) {
    return _addInteriorPier(items, f, rect, body);
  }
  if (has(const ['CANDLES'])) {
    return _addInteriorCandles(items, f, rect, body);
  }
  if (has(const ['ALTAR'])) {
    return _addInteriorAltar(items, f, rect, body);
  }
  if (has(const ['ATM'])) {
    return _addInteriorAtm(items, f, rect, body);
  }
  if (has(const ['BIKE'])) {
    return _addInteriorBike(items, f, rect, body);
  }
  if (has(const ['TIRES'])) {
    return _addInteriorTires(items, f, rect, body);
  }
  if (has(const ['TV'])) {
    return _addInteriorTv(items, f, rect, body);
  }
  if (has(const ['KITCHEN'])) {
    return _addInteriorKitchen(items, f, rect, body);
  }
  if (has(const [
    'BOARD',
    'BULLETIN',
    'NOTICE',
    'EVENTS',
    'SCHEDULE',
    'DEALS',
    'SPECIAL',
    'MENU',
    'CHALLENGE',
    'CATCH',
    'BELL WALL',
  ])) {
    return _addInteriorBoard(items, f, rect, body, label, prop);
  }
  if (has(const ['BED', 'RECOVERY'])) {
    return _addInteriorBed(items, f, rect, body, label, prop);
  }
  if (has(const ['STALL', 'VENDOR', 'PRIZE BOOTH', 'TICKETS', 'FOOD CRT'])) {
    return _addInteriorStall(items, f, rect, body, label, prop);
  }
  if (has(const ['PEW'])) {
    return _addInteriorPew(items, f, rect, body);
  }
  if (has(const ['BOOTH'])) {
    return _addInteriorBooth(items, f, rect, body);
  }
  if (has(const ['BENCH'])) {
    return _addInteriorBench(items, f, rect, body);
  }
  if (has(const ['SOFA', 'COUCH', 'LOUNGE'])) {
    return _addInteriorSofa(items, f, rect, body, label, prop);
  }
  if (has(const ['STOOL'])) {
    return _addInteriorStool(items, f, rect, body);
  }
  if (has(const ['CHAIR', 'LIFEGUARD'])) {
    return _addInteriorChair(items, f, rect, body, label);
  }
  if (has(const ['WORKBENCH'])) {
    return _addInteriorWorkbench(items, f, rect, body);
  }
  if (has(const ['PCS'])) {
    return _addInteriorComputers(items, f, rect, body);
  }
  if (has(const ['WASHERS', 'DRYERS', 'WASHER', 'DRYER', 'MACHINE'])) {
    return _addInteriorLaundry(items, f, rect, body, label, prop);
  }
  if (has(const ['COMPRESSOR', 'PUMP', 'OIL DRUM'])) {
    return _addInteriorMachineUnit(items, f, rect, body, label);
  }
  if (has(const ['PHONE'])) {
    return _addInteriorPhone(items, f, rect, body);
  }
  if (has(const ['VENDING'])) {
    return _addInteriorVending(items, f, rect, body, prop);
  }
  if (has(const ['FASHION'])) {
    return _addInteriorClothingRack(items, f, rect, body);
  }
  if (has(const ['PRODUCE'])) {
    return _addInteriorProduce(items, f, rect, body, prop);
  }
  if (has(const ['TACKLE'])) {
    return _addInteriorTackle(items, f, rect, body, prop);
  }
  if (has(const ['RADIO'])) {
    return _addInteriorRadio(items, f, rect, body);
  }
  if (has(const ['TIP JAR'])) {
    return _addInteriorTipJar(items, f, rect, body);
  }
  if (has(const ['WRENCH'])) {
    return _addInteriorLooseWrench(items, f, rect, body);
  }
  if (has(const ['CLUB CARD'])) {
    return _addInteriorCardStand(items, f, rect, body);
  }
  if (has(const ['MISPLACED BOOK'])) {
    return _addInteriorLooseBook(items, f, rect, body);
  }
  if (has(const ['FRIDGE', 'FREEZER'])) {
    return _addInteriorFridge(items, f, rect, body);
  }
  if (has(const ['ELEVATOR'])) {
    return _addInteriorElevator(items, f, rect, body);
  }
  if (has(const ['VAULT'])) {
    return _addInteriorVault(items, f, rect, body);
  }
  if (has(const ['CELLS'])) {
    return _addInteriorCells(items, f, rect, body);
  }
  if (has(const [
        'CLOSET',
        'WARDROBE',
        'CABINET',
        'LOCKERS',
        'SHELV',
        'BOOKCASE',
        'LIBRARY',
        'MANGA',
        'STATIONERY',
        'STUDY',
        'MAGAZINES',
        'SPARES',
        'STOVE',
        'GADGETS',
      ]) &&
      !label.contains('DESK')) {
    return _addInteriorStorage(items, f, rect, body, label, prop);
  }
  if (has(const [
    'TABLE',
    'DESK',
    'COUNTER',
    'TEACHER',
    'TELLER',
    'CHECKOUT',
    'RECEPTION',
    'CONSULTATION',
    'PHARMACY',
    'ESPRESSO',
    'BOOK ORDERS',
    'BLOTTER',
    'NEW ARRIVALS',
  ])) {
    return _addInteriorTableLike(items, f, rect, body, label, prop);
  }
  if (has(const ['RIDES', 'GAMES'])) {
    return _addInteriorArcade(items, f, rect, body, prop);
  }
  if (has(const ['GYM'])) {
    return _addInteriorGym(items, f, rect, body);
  }
  if (has(const ['LOST & FOUND'])) {
    return _addInteriorLostFound(items, f, rect, body, prop);
  }
  return _addInteriorGeneric(items, f, rect, body, prop);
}

// ---------------------------------------------------------------------------
// Shared interior furniture helpers
// ---------------------------------------------------------------------------

Color _propWood(Color body) => _mix(const Color(0xFF7A583A), body, 0.2);

/// Door panels for a cabinet face of length [faceLen], with optional handles
/// near the centre seam.
List<_Panel> _cabinetDoorPanels(
  double faceLen, {
  required Color body,
  required double z0,
  required double z1,
  int bays = 2,
  Color? handleColor,
}) {
  final out = <_Panel>[];
  if (faceLen <= 4 || z1 <= z0) return out;
  const gap = 3.5;
  final bayW = (faceLen - gap * (bays + 1)) / bays;
  if (bayW <= 2) return out;
  final h = z1 - z0;
  for (var i = 0; i < bays; i++) {
    final u = gap + i * (bayW + gap);
    out.add(
      _Panel(u: u, z: z0, w: bayW, h: h, color: _tone(body, 0.05), bias: 0.05),
    );
    out.add(
      _Panel(
        u: u + bayW * 0.12,
        z: z0 + h * 0.1,
        w: bayW * 0.76,
        h: h * 0.8,
        color: _tone(body, -0.09),
        bias: 0.07,
      ),
    );
    out.add(
      _Panel(
        u: u + bayW * 0.17,
        z: z0 + h * 0.15,
        w: bayW * 0.66,
        h: h * 0.7,
        color: _tone(body, 0.04),
        bias: 0.085,
      ),
    );
    if (handleColor != null) {
      final hx = i.isEven ? u + bayW - 5.5 : u + 2.5;
      out.add(
        _Panel(
          u: hx,
          z: z0 + h * 0.5 - 6,
          w: 3,
          h: 12,
          color: handleColor,
          bias: 0.11,
        ),
      );
    }
  }
  return out;
}

const List<Color> _itemAccentColors = [
  Color(0xFFD95C5C),
  Color(0xFFE8A33D),
  Color(0xFF5B9BD5),
  Color(0xFF69B06E),
  Color(0xFF9B72CF),
  Color(0xFFE07FA8),
  Color(0xFF3FA9A0),
  Color(0xFFF2D06B),
];

Color _shelfItemColor(math.Random rnd) =>
    _itemAccentColors[rnd.nextInt(_itemAccentColors.length)];

Color _vendingProductColor(math.Random rnd, int row, int col) =>
    _itemAccentColors[(rnd.nextInt(_itemAccentColors.length) + row + col) %
        _itemAccentColors.length];

// ---------------------------------------------------------------------------
// Plants, beds and soft seating
// ---------------------------------------------------------------------------

double _addInteriorPlant(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final big = label.contains('TREE');
  final base = math.min(rect.width, rect.height);
  final potR = (base * (big ? 0.24 : 0.28)).clamp(8.0, 26.0);
  final potH = big ? 24.0 : 18.0;
  final pot = _mix(body, const Color(0xFFB5704A), 0.55);
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: potR * 0.82,
    radiusTop: potR,
    z0: 0,
    z1: potH,
    color: pot,
    topColor: _tone(pot, 0.12),
    segments: 16,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: potR - 2,
    z: potH + 0.6,
    color: const Color(0xFF3A2A1E),
    bias: 0.16,
  );
  final trunkH = big ? 62.0 : 30.0;
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(cx, cy),
      width: big ? 7 : 5,
      height: big ? 7 : 5,
    ),
    potH,
    potH + trunkH,
    const Color(0xFF6B4A2F),
    topColor: const Color(0xFF7A583A),
    plinth: const Color(0xFF4E3420),
    plinthH: 3,
  );
  final top = potH + trunkH;
  final rnd = math.Random(_propSeed(prop));
  final leaf = _mix(body, const Color(0xFF3F8A3F), 0.5);
  final count = big ? 7 : 5;
  final spread = big ? 26.0 : 14.0;
  for (var i = 0; i < count; i++) {
    final a = i * 2 * math.pi / count + 0.4;
    final dx = math.cos(a) * spread * (i == 0 ? 0.0 : 0.75);
    final dy = math.sin(a) * spread * 0.7 * (i == 0 ? 0.0 : 0.75);
    final r = (big ? 20.0 : 12.0) * (0.8 + rnd.nextDouble() * 0.35);
    final z =
        top + (big ? 16.0 : 9.0) + (i == 0 ? 8.0 : 0.0) + rnd.nextDouble() * 6;
    _addSphere(
      items,
      f,
      cx + dx,
      cy + dy,
      z,
      r,
      _mix(leaf, _foliageTone(_propSeed(prop) + i, 0.05), 0.45),
      highlight: 0.5,
    );
  }
  return top + (big ? 42.0 : 26.0);
}

double _addInteriorBed(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  if (prop.art == 'home_bed.png') {
    return _addHomeBed(items, f, rect);
  }
  final twin = label.contains('BEDS') || label.contains('RECOVERY');
  final frameCol = _mix(const Color(0xFF6F4F35), body, 0.22);
  final frameDark = _tone(frameCol, -0.26);
  final frameLight = _tone(frameCol, 0.16);
  const sheet = Color(0xFFF2EDE3);
  const pillow = Color(0xFFFBF8F2);
  final duvet = _mix(body, Colors.white, 0.16);
  final duvetFold = _mix(body, Colors.white, 0.48);
  if (twin) {
    final w = rect.width;
    final gap = math.max(4.0, w * 0.04);
    final mw = (w - gap * 3) / 2;
    // Shared headboard across the top edge.
    _addRectBlock(
      items,
      f,
      Rect.fromLTWH(rect.left, rect.top, rect.width, 7),
      0,
      40,
      frameCol,
      topColor: frameLight,
      cornice: frameLight,
      corniceH: 3,
      plinth: frameDark,
      plinthH: 5,
      depthBias: 0.03,
    );
    for (var i = 0; i < 2; i++) {
      final r = Rect.fromLTWH(
        rect.left + gap + i * (mw + gap),
        rect.top + 5,
        mw,
        rect.height - 7,
      );
      _addSingleBed(
        items,
        f,
        r,
        alongY: true,
        frameCol: frameCol,
        frameDark: frameDark,
        frameLight: frameLight,
        sheet: sheet,
        pillow: pillow,
        duvet: duvet,
        duvetFold: duvetFold,
        withHeadboard: false,
      );
    }
    return 40;
  }
  final alongY = rect.height >= rect.width;
  return _addSingleBed(
    items,
    f,
    rect,
    alongY: alongY,
    frameCol: frameCol,
    frameDark: frameDark,
    frameLight: frameLight,
    sheet: sheet,
    pillow: pillow,
    duvet: duvet,
    duvetFold: duvetFold,
    withHeadboard: true,
  );
}

/// Home bed styled after the top-view sprite (assets/images/home_bed.png):
/// cherry wood corner posts with ball finials, an arched plank headboard and
/// footboard, a wide cream pillow, a folded grey sheet and a blue duvet.
double _addHomeBed(List<_Item> items, _Frame f, Rect rect) {
  const wood = Color(0xFF9C3F32);
  const woodLight = Color(0xFFC25F49);
  const woodDark = Color(0xFF70291F);
  const woodDeep = Color(0xFF4B1912);
  const sheet = Color(0xFFEDE8E0);
  const sheetLight = Color(0xFFF8F5F0);
  const sheetShade = Color(0xFFC6BFB4);
  const pillow = Color(0xFFF3E1BC);
  const pillowLight = Color(0xFFFFF4DA);
  const pillowShade = Color(0xFFD6BC8E);
  const fold = Color(0xFFD5D1CA);
  const foldLight = Color(0xFFEDEAE4);
  const foldShade = Color(0xFFAFAAA2);
  const duvet = Color(0xFF3F6FD1);
  const duvetLight = Color(0xFF7098E9);
  const duvetShade = Color(0xFF2A4B9E);

  final alongY = rect.height >= rect.width;
  final len = alongY ? rect.height : rect.width;
  final wid = alongY ? rect.width : rect.height;
  final originX = alongY ? rect.center.dx : rect.left;
  final originY = alongY ? rect.top : rect.center.dy;
  final l = _Local(originX, originY, alongY ? 0 : 1, alongY ? 1 : 0);
  final hw = wid / 2;
  const post = 13.0;

  // One shared sort depth for the whole bed: every part layers by fixed
  // bias, so nothing swaps order (and flickers) while the camera moves.
  final prevDepth = f.objectDepth;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  final originWorld = l.xy(0, 0);
  final camS =
      (f.cam.x - originWorld.$1) * l.fx + (f.cam.y - originWorld.$2) * l.fy;
  final headNear = camS < len / 2;

  void block(
    double s0,
    double s1,
    double t0,
    double t1,
    double z0,
    double z1,
    Color c, {
    Color? top,
    Color? cornice,
    double corniceH = 3,
    Color? plinth,
    double plinthH = 0,
    double bias = 0,
  }) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: s0,
      s1: s1,
      t0: t0,
      t1: t1,
      z0: z0,
      z1: z1,
      color: c,
      topColor: top,
      cornice: cornice,
      corniceH: corniceH,
      plinth: plinth,
      plinthH: plinthH,
      depthBias: bias,
    );
  }

  // Corner posts with turned ball finials.
  void cornerPosts(
    double s0,
    double s1,
    double top,
    double ballR,
    double bias,
  ) {
    for (final sign in const [-1.0, 1.0]) {
      final t0 = sign < 0 ? -hw : hw - post;
      final t1 = sign < 0 ? -hw + post : hw;
      // The post starts at the bedsheet top, so its foot and lower part
      // stay hidden inside the draped bedding.
      block(
        s0,
        s1,
        t0,
        t1,
        27,
        top,
        wood,
        top: woodLight,
        cornice: woodLight,
        corniceH: 3,
        bias: bias,
      );
      final c = l.xy((s0 + s1) / 2, (t0 + t1) / 2);
      _addSphere(
        items,
        f,
        c.$1,
        c.$2,
        top + ballR + 0.5,
        ballR,
        wood,
        bias: 0.48,
        rim: woodDeep,
        highlight: 0.9,
      );
    }
  }

  cornerPosts(0, post, 56, 5.5, headNear ? 0.38 : 0.34);
  cornerPosts(len - post, len, 46, 5.0, headNear ? 0.34 : 0.38);

  // Arched board with vertical planks, between the posts.
  void archBoard({
    required double s0,
    required double s1,
    required double baseZ,
    required double edgeZ,
    required double crownZ,
    required double bias,
  }) {
    final t0 = -hw + post - 1;
    final t1 = hw - post + 1;
    double topAt(double u) =>
        edgeZ +
        (crownZ - edgeZ) * math.pow(math.sin(math.pi * u), 0.8).toDouble();
    const segs = 12;
    _P3 wp(double s, double t, double z) => l.p(s, t, z);
    List<_P3> face(double s) {
      final pts = <_P3>[];
      for (var i = 0; i <= segs; i++) {
        final u = i / segs;
        pts.add(wp(s, t0 + (t1 - t0) * u, topAt(u)));
      }
      pts.add(wp(s, t1, baseZ));
      pts.add(wp(s, t0, baseZ));
      return pts;
    }

    // Draw the face that is farther from the camera first, then the near
    // face, then its planks and the top rim. The order depends only on which
    // side of the board the camera is on, so it stays stable.
    final cIn = l.xy(s1, 0);
    final eyeS = (f.cam.x - cIn.$1) * l.fx + (f.cam.y - cIn.$2) * l.fy;
    final innerNear = eyeS > 0;
    final farBias = bias;
    final nearBias = bias + 0.03;
    _addWorldPoly(
      items,
      f,
      face(s1),
      wood,
      bias: innerNear ? nearBias : farBias,
    );
    _addWorldPoly(
      items,
      f,
      face(s0),
      woodDark,
      bias: innerNear ? farBias : nearBias,
    );

    // Plank lines on both faces, one batch per face to keep draw items low.
    const planks = 6;
    for (final inner in const [true, false]) {
      final s = inner ? s1 : s0;
      final off = inner ? 0.3 : -0.3;
      final faceBias = (inner == innerNear) ? nearBias : farBias;
      final lines = <(List<_P3>, Color)>[];
      for (var i = 1; i < planks; i++) {
        final u = i / planks;
        final t = t0 + (t1 - t0) * u;
        final zTop = topAt(u) - 1.6;
        final zBot = baseZ + 2.0;
        if (zTop <= zBot) continue;
        lines.add((
          [
            wp(s + off, t - 0.45, zBot),
            wp(s + off, t + 0.45, zBot),
            wp(s + off, t + 0.45, zTop),
            wp(s + off, t - 0.45, zTop),
          ],
          inner ? woodDark : woodDeep,
        ));
      }
      _addPolyBatch(
        items,
        f,
        lines,
        sortDepth: f.objectDepth!,
        bias: faceBias + 0.008,
      );
    }

    // Lighter top rim following the arch.
    final rim = <(List<_P3>, Color)>[];
    for (var i = 0; i < segs; i++) {
      final u0 = i / segs;
      final u1 = (i + 1) / segs;
      final ta = t0 + (t1 - t0) * u0;
      final tb = t0 + (t1 - t0) * u1;
      final za = topAt(u0);
      final zb = topAt(u1);
      rim.add((
        [wp(s0, ta, za), wp(s1, ta, za), wp(s1, tb, zb), wp(s0, tb, zb)],
        woodLight,
      ));
    }
    _addPolyBatch(
      items,
      f,
      rim,
      sortDepth: f.objectDepth!,
      bias: nearBias + 0.05,
    );
  }

  archBoard(
    s0: 10,
    s1: 18,
    baseZ: 12,
    edgeZ: 38,
    crownZ: 50,
    bias: headNear ? 0.10 : 0.05,
  );
  archBoard(
    s0: len - 18,
    s1: len - 10,
    baseZ: 10,
    edgeZ: 24,
    crownZ: 36,
    bias: headNear ? 0.05 : 0.10,
  );

  // Mattress in a white sheet. The sheet hangs down to the floor over the
  // full footprint, so it hides the frame rail and the post feet.
  block(
    0,
    len,
    -hw,
    hw,
    0,
    27,
    sheet,
    top: sheetLight,
    cornice: sheetShade,
    corniceH: 3,
    bias: 0.14,
  );
  // One wide cream pillow at the headboard.
  block(
    22,
    78,
    -hw + 20,
    hw - 20,
    27,
    39,
    pillow,
    top: pillowLight,
    cornice: pillowShade,
    corniceH: 4,
    bias: 0.20,
  );
  // Folded grey sheet between the pillow and the duvet. It hangs down the
  // sides of the mattress to the floor, so the bed reads as one soft body:
  // the frame under the sheet stays hidden.
  block(
    84,
    114,
    -hw,
    hw,
    0,
    36,
    fold,
    top: foldLight,
    cornice: foldShade,
    corniceH: 3,
    bias: 0.20,
  );
  // Blue duvet over the foot two-thirds, draped down the sides to the floor.
  // It ends at the footboard posts, so the sheet and rail ends stay hidden.
  final d0 = 110.0;
  final d1 = len - post;
  block(
    d0,
    d1,
    -hw,
    hw,
    0,
    36,
    duvet,
    top: duvetLight,
    cornice: duvetShade,
    corniceH: 3,
    bias: 0.20,
  );
  // Soft highlight band on the duvet.
  _addPolyBatch(
    items,
    f,
    [
      (
        [
          l.p(d0 + 30, -hw + 9, 36.05),
          l.p(d0 + 40, -hw + 9, 36.05),
          l.p(d0 + 34, hw - 9, 36.05),
          l.p(d0 + 24, hw - 9, 36.05),
        ],
        duvetLight.withValues(alpha: 0.55),
      ),
    ],
    sortDepth: f.objectDepth!,
    bias: 0.32,
  );
  f.objectDepth = prevDepth;
  return 61;
}

/// Home props below are styled after their top-view art sprites, like the
/// home bed. Every piece sits flush on the floor, so no frame or foot shows
/// under the furniture.

List<_Panel> _homeGrain(
  double faceLen,
  double z0,
  double z1,
  Color light,
  Color dark, {
  int lines = 5,
  double bias = 0.03,
}) {
  final out = <_Panel>[];
  if (faceLen <= 8 || z1 <= z0) return out;
  for (var i = 0; i < lines; i++) {
    final u = faceLen * (i + 0.5) / lines;
    out.add(
      _Panel(
        u: u,
        z: z0,
        w: 1.2,
        h: (z1 - z0) * (i.isEven ? 0.86 : 0.62),
        color: i.isEven ? light : dark,
        bias: bias,
      ),
    );
  }
  return out;
}

/// Cherry wardrobe with a cornice, two framed doors and bar handles.
double _addHomeCloset(List<_Item> items, _Frame f, Rect rect) {
  const wood = Color(0xFFB85C2C);
  const woodLight = Color(0xFFD07A45);
  const woodDark = Color(0xFF8A3E1B);
  const door = Color(0xFFC66A38);
  const doorRecess = Color(0xFFA64F24);
  const doorField = Color(0xFFB9612F);
  const silver = Color(0xFFCFD3D8);
  const silverDark = Color(0xFF7C838B);
  final prevDepth = f.objectDepth;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  final len = rect.height;
  final front = <_Panel>[];
  const margin = 5.0;
  const gap = 2.0;
  final doorW = (len - margin * 2 - gap) / 2;
  for (var i = 0; i < 2; i++) {
    final u = margin + i * (doorW + gap);
    front.add(
      _Panel(u: u, z: 9, w: doorW, h: 66, color: door, bias: 0.05),
    );
    front.add(
      _Panel(
        u: u + doorW * 0.14,
        z: 15,
        w: doorW * 0.72,
        h: 46,
        color: doorRecess,
        bias: 0.07,
      ),
    );
    front.add(
      _Panel(
        u: u + doorW * 0.19,
        z: 19,
        w: doorW * 0.62,
        h: 38,
        color: doorField,
        bias: 0.085,
      ),
    );
    // Grain stripes on each door.
    for (var k = 0; k < 3; k++) {
      front.add(
        _Panel(
          u: u + doorW * (0.26 + k * 0.2),
          z: 21,
          w: 1.0,
          h: 34 - k * 4.0,
          color: k.isEven ? woodDark : woodLight,
          bias: 0.09,
        ),
      );
    }
    // Vertical bar handle near the centre seam.
    final nearLeft = i == 0;
    final hu = nearLeft ? u + doorW - 5.5 : u + 3.1;
    front.add(
      _Panel(u: hu, z: 34, w: 2.8, h: 18, color: silverDark, bias: 0.11),
    );
    front.add(
      _Panel(u: hu + 0.3, z: 35, w: 1.5, h: 16, color: silver, bias: 0.12),
    );
  }
  // Base rail and top rail.
  front.add(
    _Panel(u: 0, z: 0, w: len, h: 8, color: woodDark, bias: 0.06),
  );
  front.add(
    _Panel(u: 0, z: 76, w: len, h: 5, color: woodLight, bias: 0.06),
  );
  final sideGrain = _homeGrain(len, 6, 78, woodLight, woodDark);
  _addRectBlock(
    items,
    f,
    rect,
    0,
    81,
    wood,
    topColor: woodDark,
    panels: {
      _BoxSide.front: front,
      _BoxSide.back: sideGrain,
      _BoxSide.left: _homeGrain(rect.width, 6, 78, woodLight, woodDark),
      _BoxSide.right: _homeGrain(rect.width, 6, 78, woodLight, woodDark),
    },
  );
  // Overhanging cornice on top.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left - 3,
      rect.top - 3,
      rect.right + 3,
      rect.bottom + 3,
    ),
    81,
    89,
    woodDark,
    topColor: woodLight,
    cornice: woodLight,
    corniceH: 2.5,
    depthBias: 0.06,
  );
  f.objectDepth = prevDepth;
  return 89;
}

/// Blue three-seat sofa with rolled arms, three cushions and cream pillows.
/// One faceted round segment between two world points, with only the
/// camera-facing sides drawn so it reads as a solid 3D rod.
void _addTelescopeTube(
  List<_Item> items,
  _Frame f,
  (double, double, double) a,
  (double, double, double) b,
  double ra,
  double rb,
  Color color, {
  int segments = 10,
  double bias = 0.05,
}) {
  final ax = b.$1 - a.$1;
  final ay = b.$2 - a.$2;
  final az = b.$3 - a.$3;
  final len = math.sqrt(ax * ax + ay * ay + az * az);
  if (len < 0.01) return;
  final ux = ax / len;
  final uy = ay / len;
  final uz = az / len;
  final useZ = uz.abs() < 0.95;
  final rx = useZ ? 0.0 : 1.0;
  final rz = useZ ? 1.0 : 0.0;
  var e1x = uy * rz;
  var e1y = uz * rx - ux * rz;
  var e1z = -uy * rx;
  final e1len = math.sqrt(e1x * e1x + e1y * e1y + e1z * e1z);
  if (e1len < 0.001) return;
  e1x /= e1len;
  e1y /= e1len;
  e1z /= e1len;
  final e2x = uy * e1z - uz * e1y;
  final e2y = uz * e1x - ux * e1z;
  final e2z = ux * e1y - uy * e1x;
  final depth = f.objectDepth ?? f.cam.depthOf(b.$1, b.$2);
  final camX = f.cam.x, camY = f.cam.y, camZ = f.cam.eyeZ;
  for (var i = 0; i < segments; i++) {
    final t0 = i * 2 * math.pi / segments;
    final t1 = (i + 1) * 2 * math.pi / segments;
    final c0 = math.cos(t0), s0 = math.sin(t0);
    final c1 = math.cos(t1), s1 = math.sin(t1);
    (double, double, double) ring(
      (double, double, double) p,
      double rad,
      double c,
      double s,
    ) => (
      p.$1 + (e1x * c + e2x * s) * rad,
      p.$2 + (e1y * c + e2y * s) * rad,
      p.$3 + (e1z * c + e2z * s) * rad,
    );
    final a0 = ring(a, ra, c0, s0);
    final a1 = ring(a, ra, c1, s1);
    final b0 = ring(b, rb, c0, s0);
    final b1 = ring(b, rb, c1, s1);
    final cm = math.cos((t0 + t1) / 2);
    final sm = math.sin((t0 + t1) / 2);
    final nx = e1x * cm + e2x * sm;
    final ny = e1y * cm + e2y * sm;
    final nz = e1z * cm + e2z * sm;
    final fcx = (a0.$1 + a1.$1 + b0.$1 + b1.$1) / 4;
    final fcy = (a0.$2 + a1.$2 + b0.$2 + b1.$2) / 4;
    final fcz = (a0.$3 + a1.$3 + b0.$3 + b1.$3) / 4;
    if (nx * (camX - fcx) + ny * (camY - fcy) + nz * (camZ - fcz) <= 0) {
      continue;
    }
    final light = 0.55 * nz + 0.35 * cm + 0.10;
    final col = _tone(color, light.clamp(-0.5, 0.6) * 0.42);
    _addWorldPoly(items, f, [a0, a1, b1, b0], col, sortDepth: depth, bias: bias);
  }
}

/// Flat round cap at the end of a tube, facing [axis].
void _addTelescopeDisc(
  List<_Item> items,
  _Frame f,
  (double, double, double) centre,
  (double, double, double) axis,
  double radius,
  Color color, {
  required double depth,
  double bias = 0.09,
  int segments = 12,
}) {
  final len = math.sqrt(
    axis.$1 * axis.$1 + axis.$2 * axis.$2 + axis.$3 * axis.$3,
  );
  if (len < 0.001) return;
  final nx = axis.$1 / len;
  final ny = axis.$2 / len;
  final nz = axis.$3 / len;
  if (nx * (f.cam.x - centre.$1) +
          ny * (f.cam.y - centre.$2) +
          nz * (f.cam.eyeZ - centre.$3) <=
      0) {
    return;
  }
  final useZ = nz.abs() < 0.95;
  final rx = useZ ? 0.0 : 1.0;
  final rz = useZ ? 1.0 : 0.0;
  var e1x = ny * rz;
  var e1y = nz * rx - nx * rz;
  var e1z = -ny * rx;
  final e1len = math.sqrt(e1x * e1x + e1y * e1y + e1z * e1z);
  if (e1len < 0.001) return;
  e1x /= e1len;
  e1y /= e1len;
  e1z /= e1len;
  final e2x = ny * e1z - nz * e1y;
  final e2y = nz * e1x - nx * e1z;
  final e2z = nx * e1y - ny * e1x;
  final pts = <(double, double, double)>[];
  for (var i = 0; i < segments; i++) {
    final a = i * 2 * math.pi / segments;
    final c = math.cos(a) * radius;
    final s = math.sin(a) * radius;
    pts.add((
      centre.$1 + e1x * c + e2x * s,
      centre.$2 + e1y * c + e2y * s,
      centre.$3 + e1z * c + e2z * s,
    ));
  }
  _addWorldPoly(items, f, pts, color, sortDepth: depth, bias: bias);
}

/// Home telescope: a brass refractor on a three-legged walnut tripod,
/// standing under the centre window and aimed out through the glass.
double _addHomeTelescope(List<_Item> items, _Frame f, Rect rect) {
  const wood = Color(0xFF6B4429);
  const brass = Color(0xFFB88A46);
  const brassLight = Color(0xFFE4BF78);
  const brassDark = Color(0xFF7A5730);
  const darkMetal = Color(0xFF2B2926);
  const lensGlass = Color(0xFF5E8FB8);
  final prevDepth = f.objectDepth;
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final depth = f.cam.depthOf(cx, cy);
  f.objectDepth = depth;

  // Floor shadow under the stand.
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy + 4,
    radius: 26,
    z: 0.4,
    color: const Color(0x44000000),
    segments: 18,
    bias: 0.02,
  );

  // Tripod: three walnut legs from brass shoes up to the hub.
  const hubZ = 36.0;
  final feet = [
    Offset(cx, cy + 22),
    Offset(cx - 20, cy - 12),
    Offset(cx + 20, cy - 12),
  ];
  for (var i = 0; i < feet.length; i++) {
    final foot = feet[i];
    final hipX = cx + (foot.dx - cx) * 0.14;
    final hipY = cy + (foot.dy - cy) * 0.14;
    _addTelescopeTube(
      items,
      f,
      (foot.dx, foot.dy, 2.6),
      (hipX, hipY, hubZ),
      2.4,
      1.7,
      wood,
      segments: 7,
      bias: 0.04 + i * 0.001,
    );
    _addCylinder(
      items,
      f,
      cx: foot.dx,
      cy: foot.dy,
      radius: 3.0,
      radiusTop: 2.6,
      z0: 0,
      z1: 3.0,
      color: brassDark,
      topColor: brass,
      segments: 8,
      bias: 0.035,
    );
    // Mid-leg spreader brace toward the centre column.
    _addTelescopeTube(
      items,
      f,
      (
        foot.dx + (hipX - foot.dx) * 0.5,
        foot.dy + (hipY - foot.dy) * 0.5,
        17,
      ),
      (cx, cy, 17),
      0.9,
      0.9,
      brassDark,
      segments: 5,
      bias: 0.038,
    );
  }

  // Brass hub, centre column and mount head.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 5.2,
    radiusTop: 4.4,
    z0: hubZ - 3,
    z1: hubZ + 4,
    color: brassDark,
    topColor: brass,
    segments: 12,
    bias: 0.06,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 2.5,
    radiusTop: 2.2,
    z0: hubZ + 4,
    z1: hubZ + 12,
    color: brass,
    topColor: brassLight,
    segments: 12,
    bias: 0.06,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 4.0,
    radiusTop: 3.6,
    z0: hubZ + 12,
    z1: hubZ + 16,
    color: brassDark,
    topColor: brass,
    segments: 12,
    bias: 0.065,
  );

  // Main tube: eyepiece near the player, objective lens aimed up at the
  // window.
  final eyePt = (cx, cy + 19.0, 50.0);
  final lensPt = (cx, cy - 25.0, 58.0);
  _addTelescopeTube(
    items,
    f,
    eyePt,
    lensPt,
    3.6,
    5.3,
    brass,
    segments: 12,
    bias: 0.08,
  );
  (double, double, double) along(double t) => (
    eyePt.$1 + (lensPt.$1 - eyePt.$1) * t,
    eyePt.$2 + (lensPt.$2 - eyePt.$2) * t,
    eyePt.$3 + (lensPt.$3 - eyePt.$3) * t,
  );
  for (final t in const [0.22, 0.78]) {
    final p0 = along(t - 0.05);
    final p1 = along(t + 0.05);
    final rad = 3.6 + (5.3 - 3.6) * t + 0.5;
    _addTelescopeTube(
      items,
      f,
      p0,
      p1,
      rad,
      rad,
      brassDark,
      segments: 12,
      bias: 0.085,
    );
  }
  // Dew shield just behind the objective lens.
  final shieldA = along(0.86);
  final lensEnd = (lensPt.$1, lensPt.$2 - 3.0, lensPt.$3 + 0.7);
  _addTelescopeTube(
    items,
    f,
    shieldA,
    lensEnd,
    5.8,
    5.8,
    brassLight,
    segments: 12,
    bias: 0.088,
  );
  _addTelescopeDisc(
    items,
    f,
    lensEnd,
    (
      lensPt.$1 - eyePt.$1,
      lensPt.$2 - eyePt.$2,
      lensPt.$3 - eyePt.$3,
    ),
    4.5,
    lensGlass,
    depth: depth,
    bias: 0.098,
  );
  // Eyepiece and rubber eyecup toward the room.
  final eyeEnd = (cx, cy + 23.5, 49.0);
  _addTelescopeTube(
    items,
    f,
    eyePt,
    eyeEnd,
    2.3,
    2.0,
    darkMetal,
    segments: 10,
    bias: 0.09,
  );
  final eyeCup = (cx, cy + 25.2, 48.7);
  _addTelescopeTube(
    items,
    f,
    eyeEnd,
    eyeCup,
    2.7,
    2.9,
    const Color(0xFF141312),
    segments: 10,
    bias: 0.093,
  );
  _addTelescopeDisc(
    items,
    f,
    eyeCup,
    (0.0, 1.0, -0.15),
    2.2,
    const Color(0xFF0B0C0F),
    depth: depth,
    bias: 0.1,
  );
  // Small brass finder scope beside the main tube.
  final finderA = (cx + 4.5, cy + 9.0, 59.5);
  final finderB = (cx + 4.5, cy - 10.0, 63.6);
  _addTelescopeTube(
    items,
    f,
    finderA,
    finderB,
    1.4,
    1.7,
    brassDark,
    segments: 8,
    bias: 0.084,
  );
  _addTelescopeDisc(
    items,
    f,
    finderB,
    (0.0, finderB.$2 - finderA.$2, finderB.$3 - finderA.$3),
    1.35,
    lensGlass,
    depth: depth,
    bias: 0.09,
  );

  f.objectDepth = prevDepth;
  return 68;
}

double _addHomeSofa(List<_Item> items, _Frame f, Rect rect) {
  const blue = Color(0xFF4E6EB8);
  const blueLight = Color(0xFF7592D8);
  const blueDark = Color(0xFF3A569E);
  const blueDeep = Color(0xFF2B427C);
  const piping = Color(0xFF9DB3EA);
  const cream = Color(0xFFF0E4CF);
  const creamShade = Color(0xFFD2BE9E);
  final prevDepth = f.objectDepth;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  final alongY = rect.height >= rect.width;
  if (alongY) {
    // Seat faces +x, backrest along the left edge, arms at both ends.
    const armW = 17.0;
    const backD = 22.0;
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left + 4, rect.top, rect.right - 3, rect.bottom),
      0,
      19,
      blueDark,
      topColor: blueDeep,
      panels: {
        _BoxSide.front: [
          _Panel(
            u: 0,
            z: 15,
            w: rect.height,
            h: 2.6,
            color: piping,
            bias: 0.05,
          ),
        ],
      },
    );
    // Backrest.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left, rect.top, rect.left + backD, rect.bottom),
      0,
      44,
      blueDark,
      topColor: blue,
      cornice: piping,
      corniceH: 2.5,
      depthBias: 0.04,
    );
    // Rolled arms.
    for (final ar in [
      Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + armW),
      Rect.fromLTRB(rect.left, rect.bottom - armW, rect.right, rect.bottom),
    ]) {
      _addRectBlock(
        items,
        f,
        ar,
        0,
        34,
        blue,
        topColor: blueLight,
        cornice: piping,
        corniceH: 3,
        depthBias: 0.08,
      );
    }
    final innerT = rect.top + armW;
    final innerB = rect.bottom - armW;
    const gap = 2.5;
    final ch = (innerB - innerT - gap * 2) / 3;
    for (var i = 0; i < 3; i++) {
      final y0 = innerT + i * (ch + gap);
      // Back cushion.
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(rect.left + 18, y0 + 2, rect.left + 36, y0 + ch - 2),
        20,
        46,
        blue,
        topColor: blueLight,
        cornice: blueDeep,
        corniceH: 2.5,
        depthBias: 0.12 + i * 0.01,
      );
      // Seat cushion.
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(rect.left + 34, y0 + 1, rect.right - 4, y0 + ch - 1),
        17,
        28,
        blue,
        topColor: blueLight,
        cornice: blueDark,
        corniceH: 3,
        depthBias: 0.16 + i * 0.01,
      );
    }
    // Two cream throw pillows on the outer seats.
    for (final i in const [0, 2]) {
      final yc = innerT + i * (ch + gap) + ch / 2;
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(
          center: Offset(rect.left + 30, yc),
          width: 14,
          height: math.min(22, ch * 0.6),
        ),
        28,
        46,
        cream,
        topColor: cream,
        cornice: creamShade,
        corniceH: 2.5,
        depthBias: 0.22,
      );
    }
  } else {
    // Seat faces +y, backrest along the top edge, arms at both ends.
    const armW = 17.0;
    const backD = 22.0;
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left, rect.top + 4, rect.right, rect.bottom - 3),
      0,
      19,
      blueDark,
      topColor: blueDeep,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + backD),
      0,
      44,
      blueDark,
      topColor: blue,
      cornice: piping,
      corniceH: 2.5,
      depthBias: 0.04,
    );
    for (final ar in [
      Rect.fromLTRB(rect.left, rect.top, rect.left + armW, rect.bottom),
      Rect.fromLTRB(rect.right - armW, rect.top, rect.right, rect.bottom),
    ]) {
      _addRectBlock(
        items,
        f,
        ar,
        0,
        34,
        blue,
        topColor: blueLight,
        cornice: piping,
        corniceH: 3,
        depthBias: 0.08,
      );
    }
    final innerL = rect.left + armW;
    final innerR = rect.right - armW;
    const gap = 2.5;
    final cw = (innerR - innerL - gap * 2) / 3;
    for (var i = 0; i < 3; i++) {
      final x0 = innerL + i * (cw + gap);
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(x0 + 2, rect.top + 18, x0 + cw - 2, rect.top + 36),
        20,
        46,
        blue,
        topColor: blueLight,
        cornice: blueDeep,
        corniceH: 2.5,
        depthBias: 0.12 + i * 0.01,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(x0 + 1, rect.top + 34, x0 + cw - 1, rect.bottom - 4),
        17,
        28,
        blue,
        topColor: blueLight,
        cornice: blueDark,
        corniceH: 3,
        depthBias: 0.16 + i * 0.01,
      );
    }
    for (final i in const [0, 2]) {
      final xc = innerL + i * (cw + gap) + cw / 2;
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(
          center: Offset(xc, rect.top + 30),
          width: math.min(22, cw * 0.6),
          height: 14,
        ),
        28,
        46,
        cream,
        topColor: cream,
        cornice: creamShade,
        corniceH: 2.5,
        depthBias: 0.22,
      );
    }
  }
  f.objectDepth = prevDepth;
  return 46;
}

/// Cherry media console with doors, open shelf, soundbar and a flat screen.
double _addHomeTv(List<_Item> items, _Frame f, Rect rect) {
  const wood = Color(0xFFB85C2C);
  const woodLight = Color(0xFFD07A45);
  const woodDark = Color(0xFF8A3E1B);
  const woodDeep = Color(0xFF5E240E);
  const dark = Color(0xFF2B2E33);
  const darkLight = Color(0xFF3D4148);
  const screen = Color(0xFF162A52);
  const screenGlow = Color(0xFF3A5C9A);
  const bezel = Color(0xFF0D1015);
  final prevDepth = f.objectDepth;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  final len = rect.height;
  final alongY = rect.height >= rect.width;
  if (alongY) {
    // Console along the left wall, face toward +x.
    final front = <_Panel>[];
    final sideW = len * 0.27;
    for (var i = 0; i < 2; i++) {
      final u = i == 0 ? 5.0 : len - sideW - 1;
      front.add(
        _Panel(u: u, z: 4, w: sideW, h: 15, color: woodLight, bias: 0.05),
      );
      front.add(
        _Panel(
          u: u + sideW * 0.16,
          z: 6,
          w: sideW * 0.68,
          h: 11,
          color: wood,
          bias: 0.07,
        ),
      );
    }
    // Open centre shelf with two devices.
    front.add(
      _Panel(
        u: sideW + 7,
        z: 3,
        w: len - sideW * 2 - 14,
        h: 17,
        color: woodDeep,
        bias: 0.05,
      ),
    );
    front.add(
      _Panel(
        u: sideW + 9,
        z: 6,
        w: len - sideW * 2 - 18,
        h: 1.6,
        color: woodDark,
        bias: 0.06,
      ),
    );
    front.add(
      _Panel(
        u: sideW + 12,
        z: 10,
        w: len - sideW * 2 - 24,
        h: 3.2,
        color: darkLight,
        bias: 0.08,
      ),
    );
    front.add(
      _Panel(
        u: sideW + 14,
        z: 15,
        w: len - sideW * 2 - 28,
        h: 3.6,
        color: const Color(0xFFC9A46A),
        bias: 0.08,
      ),
    );
    _addRectBlock(
      items,
      f,
      rect,
      0,
      23,
      wood,
      topColor: woodLight,
      cornice: woodLight,
      corniceH: 2.5,
      panels: {_BoxSide.front: front},
    );
    // Soundbar.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        rect.left + 4,
        rect.top + 12,
        rect.left + 11,
        rect.bottom - 12,
      ),
      23,
      30,
      dark,
      topColor: darkLight,
      depthBias: 0.08,
    );
    // Screen on a short neck.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(rect.left + 8, rect.center.dy),
        width: 5,
        height: 14,
      ),
      23,
      36,
      dark,
      topColor: darkLight,
      depthBias: 0.1,
    );
    final tv = Rect.fromLTRB(
      rect.left + 1,
      rect.top + 12,
      rect.left + 6,
      rect.bottom - 12,
    );
    final tvLen = tv.height;
    _addRectBlock(
      items,
      f,
      tv,
      35,
      99,
      bezel,
      topColor: const Color(0xFF2D3340),
      cornice: darkLight,
      corniceH: 1.5,
      depthBias: 0.12,
      panels: {
        _BoxSide.front: [
          _Panel(
            u: 3,
            z: 38,
            w: tvLen - 6,
            h: 58,
            color: screen,
            bias: 0.05,
          ),
          _Panel(
            u: tvLen * 0.5,
            z: 62,
            w: tvLen * 0.44,
            h: 32,
            color: screenGlow,
            bias: 0.06,
          ),
          _Panel(
            u: tvLen * 0.58,
            z: 66,
            w: tvLen * 0.3,
            h: 26,
            color: const Color(0xFF6A8CC8),
            bias: 0.065,
          ),
        ],
      },
    );
    f.objectDepth = prevDepth;
    return 99;
  }
  // Fallback: free-standing console facing +y.
  final front = <_Panel>[];
  for (final slot in const [
    [8.0, 0.24],
    [0.42, 0.2],
    [0.68, 0.24],
  ]) {
    front.add(
      _Panel(
        u: rect.width * slot[0],
        z: 4,
        w: rect.width * slot[1],
        h: 15,
        color: woodLight,
        bias: 0.05,
      ),
    );
  }
  _addRectBlock(
    items,
    f,
    rect,
    0,
    23,
    wood,
    topColor: woodLight,
    cornice: woodLight,
    corniceH: 2.5,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left + 4,
      rect.top + 12,
      rect.right - 4,
      rect.top + 19,
    ),
    23,
    30,
    dark,
    topColor: darkLight,
    depthBias: 0.08,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left + 12,
      rect.top + 1,
      rect.right - 12,
      rect.top + 6,
    ),
    35,
    99,
    bezel,
    topColor: const Color(0xFF2D3340),
    depthBias: 0.12,
  );
  f.objectDepth = prevDepth;
  return 99;
}

/// Cream corner kitchen with a wood worktop, sink, stove and upper cabinets.
double _addHomeKitchen(List<_Item> items, _Frame f, Rect rect) {
  const cream = Color(0xFFEFE3C8);
  const creamDark = Color(0xFFCDBE9C);
  const creamLight = Color(0xFFF7EEDA);
  const top = Color(0xFFC08048);
  const topLight = Color(0xFFD89C60);
  const silver = Color(0xFFC9CDD2);
  const steel = Color(0xFFAEB3BA);
  const dark = Color(0xFF2C2F33);
  const tile = Color(0xFFD9DEDC);
  final prevDepth = f.objectDepth;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  final runW = math.min(46.0, rect.width * 0.34);
  final runH = math.min(44.0, rect.height * 0.26);
  // Base run along the north side, doors on the south (+y) face.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + runH),
    0,
    38,
    cream,
    topColor: creamDark,
    cornice: creamDark,
    corniceH: 2.5,
    panels: {
      _BoxSide.right: _cabinetDoorPanels(
        rect.width,
        body: cream,
        z0: 3,
        z1: 35,
        bays: 3,
        handleColor: silver,
      ),
    },
  );
  // Base run along the east side, doors on the west (-x) face.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.right - runW,
      rect.top + runH,
      rect.right,
      rect.bottom,
    ),
    0,
    38,
    cream,
    cornice: creamDark,
    corniceH: 2.5,
    panels: {
      _BoxSide.back: _cabinetDoorPanels(
        rect.height - runH,
        body: cream,
        z0: 3,
        z1: 35,
        bays: 2,
        handleColor: silver,
      ),
    },
    depthBias: 0.02,
  );
  // Wood worktops with a small overhang.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left - 2, rect.top, rect.right, rect.top + runH + 2),
    38,
    44,
    top,
    topColor: topLight,
    cornice: topLight,
    corniceH: 2,
    depthBias: 0.05,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.right - runW,
      rect.top + runH + 2,
      rect.right,
      rect.bottom + 2,
    ),
    38,
    44,
    top,
    topColor: topLight,
    cornice: topLight,
    corniceH: 2,
    depthBias: 0.04,
  );
  // Sink and faucet on the north worktop.
  _addPolyBatch(
    items,
    f,
    [
      (
        [
          (rect.left + 8, rect.top + 12, 44.15),
          (rect.left + 8, rect.top + runH - 12, 44.15),
          (rect.left + 54, rect.top + runH - 12, 44.15),
          (rect.left + 54, rect.top + 12, 44.15),
        ],
        steel,
      ),
      (
        [
          (rect.left + 11, rect.top + 15, 44.25),
          (rect.left + 11, rect.top + runH - 15, 44.25),
          (rect.left + 51, rect.top + runH - 15, 44.25),
          (rect.left + 51, rect.top + 15, 44.25),
        ],
        const Color(0xFF8E949C),
      ),
    ],
    sortDepth: f.objectDepth!,
    bias: 0.07,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(rect.left + 30, rect.top + 8),
      width: 3.4,
      height: 3.4,
    ),
    44,
    58,
    silver,
    topColor: silver,
    depthBias: 0.1,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left + 28.4,
      rect.top + 8,
      rect.left + 31.6,
      rect.top + 24,
    ),
    57,
    60,
    silver,
    topColor: silver,
    depthBias: 0.1,
  );
  // Stove on the east worktop, oven door on the west face below it.
  _addPolyBatch(
    items,
    f,
    [
      (
        [
          (rect.right - runW + 8, rect.bottom - 62, 44.15),
          (rect.right - runW + 8, rect.bottom - 8, 44.15),
          (rect.right - 6, rect.bottom - 8, 44.15),
          (rect.right - 6, rect.bottom - 62, 44.15),
        ],
        dark,
      ),
      (
        [
          (rect.right - runW + 13, rect.bottom - 56, 44.25),
          (rect.right - runW + 13, rect.bottom - 38, 44.25),
          (rect.right - 12, rect.bottom - 38, 44.25),
          (rect.right - 12, rect.bottom - 56, 44.25),
        ],
        const Color(0xFF4A4F56),
      ),
      (
        [
          (rect.right - runW + 13, rect.bottom - 32, 44.25),
          (rect.right - runW + 13, rect.bottom - 14, 44.25),
          (rect.right - 12, rect.bottom - 14, 44.25),
          (rect.right - 12, rect.bottom - 32, 44.25),
        ],
        const Color(0xFF4A4F56),
      ),
    ],
    sortDepth: f.objectDepth!,
    bias: 0.075,
  );
  final eastLen = rect.height - runH;
  final westFace = <_Panel>[
    const _Panel(
      u: 0,
      z: 0,
      w: 0,
      h: 0,
      color: cream,
    ),
  ]..clear();
  westFace.addAll(
    _cabinetDoorPanels(
      eastLen,
      body: cream,
      z0: 3,
      z1: 35,
      bays: 2,
      handleColor: silver,
    ),
  );
  // Oven door: dark glass with a silver handle and a control strip.
  final ovenU = eastLen - 62;
  westFace.add(
    _Panel(u: ovenU, z: 8, w: 54, h: 24, color: dark, bias: 0.12),
  );
  westFace.add(
    _Panel(
      u: ovenU + 5,
      z: 12,
      w: 44,
      h: 16,
      color: const Color(0xFF3B4A42),
      bias: 0.13,
    ),
  );
  westFace.add(
    _Panel(u: ovenU, z: 33, w: 54, h: 1.6, color: silver, bias: 0.13),
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.right - runW,
      rect.top + runH,
      rect.right,
      rect.bottom,
    ),
    0,
    38,
    cream,
    panels: {_BoxSide.back: westFace},
    depthBias: 0.03,
  );
  // Tiled backsplash strip above the worktop.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left, rect.top + runH - 2, rect.right - runW, rect.top + runH),
    44,
    62,
    tile,
    topColor: tile,
    depthBias: 0.06,
  );
  // Upper cabinets on the north wall.
  final upW = rect.width - runW - 6;
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left, rect.top, rect.left + upW, rect.top + 22),
    62,
    96,
    creamLight,
    topColor: creamLight,
    cornice: creamDark,
    corniceH: 2.5,
    panels: {
      _BoxSide.right: _cabinetDoorPanels(
        upW,
        body: creamLight,
        z0: 3,
        z1: 31,
        bays: 3,
        handleColor: silver,
      ),
    },
    depthBias: 0.08,
  );
  // Upper cabinet return on the east wall, with a microwave under it.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.right - 22,
      rect.top,
      rect.right,
      rect.top + 66,
    ),
    62,
    96,
    creamLight,
    topColor: creamLight,
    cornice: creamDark,
    corniceH: 2.5,
    panels: {
      _BoxSide.back: _cabinetDoorPanels(
        66,
        body: creamLight,
        z0: 3,
        z1: 31,
        bays: 2,
        handleColor: silver,
      ),
    },
    depthBias: 0.09,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.right - 50,
      rect.top + 6,
      rect.right - 22,
      rect.top + 22,
    ),
    66,
    80,
    const Color(0xFFE4E6E8),
    topColor: creamLight,
    cornice: creamDark,
    corniceH: 1.5,
    panels: {
      _BoxSide.right: [
        const _Panel(
          u: 3,
          z: 68,
          w: 20,
          h: 9,
          color: dark,
          bias: 0.05,
        ),
        const _Panel(
          u: 25,
          z: 69,
          w: 1.6,
          h: 7,
          color: silver,
          bias: 0.06,
        ),
      ],
    },
    depthBias: 0.1,
  );
  f.objectDepth = prevDepth;
  return 96;
}

/// Cherry plank table with an apron, four solid legs and a vase of daisies.
double _addHomeTable(List<_Item> items, _Frame f, Rect rect) {
  const wood = Color(0xFFC4652F);
  const woodLight = Color(0xFFDD8147);
  const woodDark = Color(0xFF8E3F1C);
  const woodDeep = Color(0xFF6B2C12);
  final prevDepth = f.objectDepth;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  const leg = 14.0;
  // Four legs flush with the floor.
  for (final c in [
    Offset(rect.left + leg / 2, rect.top + leg / 2),
    Offset(rect.right - leg / 2, rect.top + leg / 2),
    Offset(rect.left + leg / 2, rect.bottom - leg / 2),
    Offset(rect.right - leg / 2, rect.bottom - leg / 2),
  ]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: c, width: leg, height: leg),
      0,
      33,
      woodDark,
      topColor: woodDark,
      cornice: wood,
      corniceH: 3,
      depthBias: 0.02,
    );
  }
  // Apron under the top.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left + leg - 2,
      rect.top + leg - 2,
      rect.right - leg + 2,
      rect.bottom - leg + 2,
    ),
    22,
    33,
    woodDark,
    topColor: woodDeep,
    depthBias: 0.03,
  );
  // Thick plank top with an overhang.
  final top = Rect.fromLTRB(
    rect.left - 3,
    rect.top - 3,
    rect.right + 3,
    rect.bottom + 3,
  );
  _addRectBlock(
    items,
    f,
    top,
    33,
    40,
    wood,
    topColor: woodLight,
    cornice: woodLight,
    corniceH: 2.5,
    depthBias: 0.05,
  );
  // Plank seams across the top.
  final seams = <(List<_P3>, Color)>[];
  for (final k in const [0.3, 0.55, 0.78]) {
    final y = top.top + top.height * k;
    seams.add((
      [
        (top.left + 2, y - 0.5, 40.18),
        (top.right - 2, y - 0.5, 40.18),
        (top.right - 2, y + 0.5, 40.18),
        (top.left + 2, y + 0.5, 40.18),
      ],
      woodDark.withValues(alpha: 0.55),
    ));
    seams.add((
      [
        (top.left + 6, y + 2.0, 40.16),
        (top.right - 10 - k * 30, y + 2.0, 40.16),
        (top.right - 10 - k * 30, y + 2.9, 40.16),
        (top.left + 6, y + 2.9, 40.16),
      ],
      woodLight.withValues(alpha: 0.45),
    ));
  }
  _addPolyBatch(items, f, seams, sortDepth: f.objectDepth!, bias: 0.07);
  // White vase with daisies at the centre of the top.
  final vx = rect.center.dx;
  final vy = rect.center.dy;
  _addCylinder(
    items,
    f,
    cx: vx,
    cy: vy,
    radius: 7,
    radiusTop: 9,
    z0: 40,
    z1: 50,
    color: const Color(0xFFE9E6E0),
    topColor: const Color(0xFFF7F5F0),
    segments: 14,
    bias: 0.12,
  );
  _addCylinder(
    items,
    f,
    cx: vx,
    cy: vy,
    radius: 5.6,
    radiusTop: 6.4,
    z0: 50,
    z1: 59,
    color: const Color(0xFFF2F0EB),
    topColor: const Color(0xFFFFFDF8),
    segments: 14,
    bias: 0.12,
  );
  const stems = 7;
  for (var i = 0; i < stems; i++) {
    final a = i * 2 * math.pi / stems + 0.3;
    final r = i == 0 ? 0.0 : 11.0;
    final fx = vx + math.cos(a) * r;
    final fy = vy + math.sin(a) * r * 0.8;
    final fz = 66.0 + (i == 0 ? 4.0 : (i.isEven ? 0.0 : 3.0));
    _addSphere(
      items,
      f,
      fx,
      fy,
      fz,
      4.2,
      const Color(0xFFFFFDF2),
      bias: 0.18,
      rim: const Color(0xFFD9D4C4),
      highlight: 0.8,
    );
    _addSphere(
      items,
      f,
      fx,
      fy,
      fz + 1.0,
      1.8,
      const Color(0xFFF2C230),
      bias: 0.2,
      highlight: 0.6,
    );
    if (i.isOdd) {
      _addSphere(
        items,
        f,
        vx + math.cos(a) * r * 0.5,
        vy + math.sin(a) * r * 0.4,
        59.5,
        2.8,
        const Color(0xFF4C8A44),
        bias: 0.15,
        highlight: 0.5,
      );
    }
  }
  f.objectDepth = prevDepth;
  return 74;
}

double _addSingleBed(
  List<_Item> items,
  _Frame f,
  Rect r, {
  required bool alongY,
  required Color frameCol,
  required Color frameDark,
  required Color frameLight,
  required Color sheet,
  required Color pillow,
  required Color duvet,
  required Color duvetFold,
  required bool withHeadboard,
}) {
  final hb = alongY
      ? Rect.fromLTWH(r.left, r.top, r.width, 8)
      : Rect.fromLTRB(r.left, r.top, r.left + 8, r.bottom);
  // Low frame with a plinth shadow.
  _addRectBlock(
    items,
    f,
    r,
    0,
    11,
    frameDark,
    topColor: frameCol,
    plinth: _tone(frameDark, -0.2),
    plinthH: 5,
  );
  if (withHeadboard) {
    _addRectBlock(
      items,
      f,
      hb,
      0,
      42,
      frameCol,
      topColor: frameLight,
      cornice: frameLight,
      corniceH: 3,
      plinth: frameDark,
      plinthH: 5,
      depthBias: 0.04,
    );
  }
  final mat = alongY
      ? Rect.fromLTRB(r.left + 5, r.top + 8, r.right - 5, r.bottom - 4)
      : Rect.fromLTRB(r.left + 8, r.top + 5, r.right - 4, r.bottom - 5);
  _addRectBlock(
    items,
    f,
    mat,
    11,
    24,
    sheet,
    topColor: const Color(0xFFFCFAF5),
    cornice: const Color(0xFFE4DCCE),
    corniceH: 2,
    depthBias: 0.05,
  );
  // Duvet over the foot two-thirds.
  final duvetRect = alongY
      ? Rect.fromLTRB(
          mat.left + 2,
          mat.top + mat.height * 0.34,
          mat.right - 2,
          mat.bottom - 2,
        )
      : Rect.fromLTRB(
          mat.left + mat.width * 0.34,
          mat.top + 2,
          mat.right - 2,
          mat.bottom - 2,
        );
  _addRectBlock(
    items,
    f,
    duvetRect,
    24,
    28,
    duvet,
    topColor: _mix(duvet, Colors.white, 0.22),
    cornice: _tone(duvet, -0.14),
    corniceH: 2,
    depthBias: 0.08,
  );
  // Turned-down sheet fold at the head edge of the duvet.
  final fold = alongY
      ? Rect.fromLTRB(
          duvetRect.left,
          duvetRect.top,
          duvetRect.right,
          duvetRect.top + 9,
        )
      : Rect.fromLTRB(
          duvetRect.left,
          duvetRect.top,
          duvetRect.left + 9,
          duvetRect.bottom,
        );
  _addRectBlock(
    items,
    f,
    fold,
    24,
    29.5,
    duvetFold,
    topColor: _mix(duvetFold, Colors.white, 0.3),
    cornice: _tone(duvetFold, -0.1),
    corniceH: 2,
    depthBias: 0.1,
  );
  // Pillows near the headboard.
  final innerW = alongY ? mat.width : mat.height;
  final two = innerW > 96;
  const pillowGap = 5.0;
  final pillowLen = alongY
      ? (mat.height * 0.18).clamp(16.0, 30.0).toDouble()
      : (mat.width * 0.18).clamp(16.0, 30.0).toDouble();
  if (two) {
    final pw = (innerW - pillowGap - 8) / 2;
    for (var i = 0; i < 2; i++) {
      final Rect pr;
      if (alongY) {
        final x0 = mat.left + 4 + i * (pw + pillowGap);
        pr = Rect.fromLTWH(x0, mat.top + 5, pw, pillowLen);
      } else {
        final y0 = mat.top + 4 + i * (pw + pillowGap);
        pr = Rect.fromLTWH(mat.left + 5, y0, pillowLen, pw);
      }
      _addBedPillow(items, f, pr, pillow, 0.12 + i * 0.01);
    }
  } else {
    final Rect pr;
    if (alongY) {
      pr = Rect.fromLTWH(mat.left + 8, mat.top + 5, mat.width - 16, pillowLen);
    } else {
      pr = Rect.fromLTWH(mat.left + 5, mat.top + 8, pillowLen, mat.height - 16);
    }
    _addBedPillow(items, f, pr, pillow, 0.12);
  }
  return 42;
}

void _addBedPillow(
  List<_Item> items,
  _Frame f,
  Rect r,
  Color color,
  double bias,
) {
  _addRectBlock(
    items,
    f,
    r,
    24,
    32,
    color,
    topColor: Colors.white,
    cornice: const Color(0xFFE6DFD2),
    corniceH: 3,
    depthBias: bias,
  );
}

double _addInteriorSofa(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final alongY = rect.height > rect.width;
  final dark = _tone(_mix(body, const Color(0xFF1F2633), 0.25), -0.12);
  final cushion = _mix(body, Colors.white, 0.18);
  final back = _tone(body, -0.08);
  final piping = _mix(body, Colors.white, 0.32);
  final armCol = _tone(body, -0.04);
  final armTop = _mix(body, Colors.white, 0.08);
  final throwCol = _mix(body, const Color(0xFFFFE9C4), 0.42);
  _addRectBlock(
    items,
    f,
    rect,
    0,
    11,
    dark,
    topColor: dark,
    plinth: _tone(dark, -0.22),
    plinthH: 4,
  );
  final hasThrow =
      label.contains('COZY') ||
      label.contains('LOUNGE') ||
      label.contains('READING');
  if (!alongY) {
    final armW = math.min(14.0, rect.width * 0.12);
    final backD = math.min(20.0, rect.height * 0.3);
    // Backrest along the top edge.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + backD),
      10,
      42,
      back,
      topColor: _tone(back, 0.12),
      cornice: piping,
      corniceH: 2.5,
      depthBias: 0.05,
    );
    // Arms at both ends.
    for (final ar in [
      Rect.fromLTRB(rect.left, rect.top, rect.left + armW, rect.bottom),
      Rect.fromLTRB(rect.right - armW, rect.top, rect.right, rect.bottom),
    ]) {
      _addRectBlock(
        items,
        f,
        ar,
        10,
        31,
        armCol,
        topColor: armTop,
        cornice: piping,
        corniceH: 2.5,
        depthBias: 0.07,
      );
    }
    // Seat cushions between the arms.
    final innerL = rect.left + armW;
    final innerR = rect.right - armW;
    final n = innerR - innerL > 112 ? 3 : 2;
    const gap = 4.0;
    final cw = (innerR - innerL - gap * (n - 1)) / n;
    for (var i = 0; i < n; i++) {
      final x0 = innerL + i * (cw + gap);
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(x0, rect.top + backD - 2, x0 + cw, rect.bottom - 2),
        10,
        27,
        cushion,
        topColor: _mix(cushion, Colors.white, 0.14),
        cornice: _tone(cushion, -0.12),
        corniceH: 3,
        depthBias: 0.09 + i * 0.01,
      );
    }
    if (hasThrow) {
      final tw = math.min(cw * 0.55, 26.0);
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(
          innerL + 6,
          rect.top + backD + 2,
          innerL + 6 + tw,
          rect.top + backD + 2 + tw * 0.72,
        ),
        27,
        35,
        throwCol,
        topColor: _mix(throwCol, Colors.white, 0.25),
        cornice: _tone(throwCol, -0.12),
        corniceH: 2.5,
        depthBias: 0.15,
      );
    }
  } else {
    final armD = math.min(14.0, rect.height * 0.12);
    final backW = math.min(20.0, rect.width * 0.3);
    // Backrest along the left edge.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left, rect.top, rect.left + backW, rect.bottom),
      10,
      42,
      back,
      topColor: _tone(back, 0.12),
      cornice: piping,
      corniceH: 2.5,
      depthBias: 0.05,
    );
    for (final ar in [
      Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + armD),
      Rect.fromLTRB(rect.left, rect.bottom - armD, rect.right, rect.bottom),
    ]) {
      _addRectBlock(
        items,
        f,
        ar,
        10,
        31,
        armCol,
        topColor: armTop,
        cornice: piping,
        corniceH: 2.5,
        depthBias: 0.07,
      );
    }
    final innerT = rect.top + armD;
    final innerB = rect.bottom - armD;
    final n = innerB - innerT > 150 ? 3 : 2;
    const gap = 4.0;
    final ch = (innerB - innerT - gap * (n - 1)) / n;
    for (var i = 0; i < n; i++) {
      final y0 = innerT + i * (ch + gap);
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(rect.left + backW - 2, y0, rect.right - 2, y0 + ch),
        10,
        27,
        cushion,
        topColor: _mix(cushion, Colors.white, 0.14),
        cornice: _tone(cushion, -0.12),
        corniceH: 3,
        depthBias: 0.09 + i * 0.01,
      );
    }
    if (hasThrow) {
      final tl = math.min(ch * 0.55, 30.0);
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(
          rect.left + backW + 2,
          innerT + 8,
          rect.left + backW + 4 + tl * 0.72,
          innerT + 8 + tl,
        ),
        27,
        35,
        throwCol,
        topColor: _mix(throwCol, Colors.white, 0.25),
        cornice: _tone(throwCol, -0.12),
        corniceH: 2.5,
        depthBias: 0.15,
      );
    }
  }
  return 42;
}

double _addInteriorPew(List<_Item> items, _Frame f, Rect rect, Color body) {
  final wood = _mix(body, const Color(0xFF8A5A2B), 0.32);
  final dark = _tone(wood, -0.28);
  final light = _tone(wood, 0.17);
  // Seat slab with an overhanging lip.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left + 2,
      rect.top + 14,
      rect.right - 2,
      rect.bottom - 6,
    ),
    12,
    26,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 6,
    depthBias: 0.02,
  );
  // Carved end panels.
  for (final er in [
    Rect.fromLTRB(rect.left, rect.top, rect.left + 9, rect.bottom),
    Rect.fromLTRB(rect.right - 9, rect.top, rect.right, rect.bottom),
  ]) {
    _addRectBlock(
      items,
      f,
      er,
      0,
      36,
      wood,
      topColor: light,
      cornice: light,
      corniceH: 3,
      plinth: dark,
      plinthH: 5,
      depthBias: 0.04,
    );
  }
  // Backrest and top rail.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left + 4, rect.top, rect.right - 4, rect.top + 12),
    26,
    52,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 4,
    depthBias: 0.05,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left + 2, rect.top - 1, rect.right - 2, rect.top + 13),
    52,
    58,
    _tone(wood, 0.08),
    topColor: light,
    cornice: light,
    corniceH: 3,
    depthBias: 0.06,
  );
  // Kneeler bar near the front aisle.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(
      rect.left + 12,
      rect.bottom - 12,
      rect.right - 12,
      rect.bottom - 4,
    ),
    0,
    8,
    dark,
    topColor: _tone(dark, 0.15),
  );
  return 58;
}

double _addInteriorBench(List<_Item> items, _Frame f, Rect rect, Color body) {
  final wood = _mix(body, const Color(0xFFC79A6B), 0.4);
  final light = _tone(wood, 0.17);
  const metal = Color(0xFF4E5862);
  final metalLight = _mix(metal, wood, 0.25);
  // Support frames under the seat.
  for (final fx in [0.17, 0.83]) {
    final lx = rect.left + rect.width * fx;
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(lx, rect.center.dy),
        width: 7.5,
        height: rect.height * 0.78,
      ),
      0,
      15,
      metal,
      topColor: metalLight,
      plinth: _tone(metal, -0.2),
      plinthH: 3,
    );
  }
  // Three seat slats.
  final slatD = (rect.height - 8) / 3;
  for (var i = 0; i < 3; i++) {
    final y0 = rect.top + 2 + i * (slatD + 1.5);
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left, y0, rect.right, y0 + slatD),
      15,
      21,
      wood,
      topColor: light,
      cornice: light,
      corniceH: 2,
      depthBias: 0.04 + i * 0.01,
    );
  }
  // Backrest posts and two slats.
  for (final fx in [0.17, 0.83]) {
    final px = rect.left + rect.width * fx - 4;
    _addRectBlock(
      items,
      f,
      Rect.fromLTWH(px, rect.top, 8, 8),
      21,
      46,
      metal,
      topColor: metalLight,
      plinth: _tone(metal, -0.2),
      plinthH: 3,
      depthBias: 0.03,
    );
  }
  for (final z in [28.0, 37.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left + 6, rect.top, rect.right - 6, rect.top + 7),
      z,
      z + 6,
      wood,
      topColor: light,
      cornice: light,
      corniceH: 2,
      depthBias: 0.07,
    );
  }
  return 46;
}

double _addInteriorStool(List<_Item> items, _Frame f, Rect rect, Color body) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final metal = _tone(_propWood(body), -0.32);
  final r = math.min(rect.width, rect.height) * 0.32;
  // Pedestal base and column.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: r * 0.7,
    z0: 0,
    z1: 4,
    color: metal,
    topColor: _tone(metal, 0.18),
    segments: 14,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 3.6,
    z0: 4,
    z1: 18,
    color: metal,
    topColor: _tone(metal, 0.15),
    segments: 10,
  );
  // Padded seat.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: r,
    radiusTop: r * 0.96,
    z0: 18,
    z1: 27,
    color: _mix(body, Colors.white, 0.12),
    topColor: _mix(body, Colors.white, 0.28),
    segments: 18,
  );
  return 27;
}

double _addInteriorChair(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
) {
  final lifeguard = label.contains('LIFEGUARD');
  final armchair = label.contains('READING') || lifeguard;
  final plural = label.contains('CHAIRS');
  if (plural && rect.width > rect.height * 1.1) {
    const gap = 6.0;
    final cw = (rect.width - gap) / 2;
    var top = 0.0;
    for (var i = 0; i < 2; i++) {
      final r = Rect.fromLTWH(
        rect.left + i * (cw + gap),
        rect.top,
        cw,
        rect.height,
      );
      top = math.max(
        top,
        _addOneChair(items, f, r, body, armchair: armchair, tall: lifeguard),
      );
    }
    return top;
  }
  return _addOneChair(
    items,
    f,
    rect,
    body,
    armchair: armchair,
    tall: lifeguard,
  );
}

double _addOneChair(
  List<_Item> items,
  _Frame f,
  Rect r,
  Color body, {
  required bool armchair,
  required bool tall,
}) {
  final wood = _mix(const Color(0xFF6F4F35), body, armchair ? 0.35 : 0.18);
  final dark = _tone(wood, -0.28);
  final light = _tone(wood, 0.17);
  final cushion = _mix(body, Colors.white, 0.14);
  final seatZ0 = tall ? 30.0 : 15.0;
  final legW = tall ? 7.0 : 5.5;
  for (final cx in [r.left + 6, r.right - 6]) {
    for (final cy in [r.top + 8, r.bottom - 8]) {
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(cx, cy), width: legW, height: legW),
        0,
        seatZ0,
        wood,
        topColor: light,
        plinth: dark,
        plinthH: 3,
      );
    }
  }
  // Seat frame.
  _addRectBlock(
    items,
    f,
    r,
    seatZ0,
    seatZ0 + 5,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 2,
    plinth: dark,
    plinthH: 2,
    depthBias: 0.04,
  );
  final cush = _insetRect(r, 4, 4);
  _addRectBlock(
    items,
    f,
    cush,
    seatZ0 + 5,
    seatZ0 + 13,
    cushion,
    topColor: _mix(cushion, Colors.white, 0.16),
    cornice: _tone(cushion, -0.12),
    corniceH: 2.5,
    depthBias: 0.08,
  );
  final backH = tall ? 68.0 : (armchair ? 52.0 : 48.0);
  const backD = 9.0;
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(r.left + 2, r.top, r.right - 2, r.top + backD),
    seatZ0 + 4,
    backH,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 3,
    depthBias: 0.06,
  );
  // Padded back panel facing into the room.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(r.left + 8, r.top + backD, r.right - 8, r.top + backD + 4),
    seatZ0 + 15,
    backH - 5,
    cushion,
    topColor: _tone(cushion, 0.08),
    cornice: _tone(cushion, -0.14),
    corniceH: 2,
    depthBias: 0.1,
  );
  if (armchair) {
    final aw = math.min(12.0, r.width * 0.15);
    for (final ar in [
      Rect.fromLTRB(r.left, r.top + backD, r.left + aw, r.bottom - 2),
      Rect.fromLTRB(r.right - aw, r.top + backD, r.right, r.bottom - 2),
    ]) {
      _addRectBlock(
        items,
        f,
        ar,
        seatZ0 + 2,
        seatZ0 + 18,
        wood,
        topColor: light,
        cornice: light,
        corniceH: 3,
        plinth: dark,
        plinthH: 3,
        depthBias: 0.09,
      );
    }
  }
  return backH;
}

double _addInteriorBooth(List<_Item> items, _Frame f, Rect rect, Color body) {
  final wood = _mix(body, const Color(0xFF8A5A2B), 0.3);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.17);
  final seatCol = _mix(body, const Color(0xFF7A3E2A), 0.45);
  final seatLight = _tone(seatCol, 0.14);
  final benchW = math.min(24.0, rect.width * 0.22);
  // Facing benches at the outer edges.
  for (final side in [0, 1]) {
    final outer = side == 0 ? rect.left : rect.right;
    final dir = side == 0 ? 1.0 : -1.0;
    final backRect = Rect.fromLTRB(
      side == 0 ? outer : outer - 8,
      rect.top,
      side == 0 ? outer + 8 : outer,
      rect.bottom,
    );
    _addRectBlock(
      items,
      f,
      backRect,
      10,
      44,
      wood,
      topColor: light,
      cornice: light,
      corniceH: 3,
      plinth: dark,
      plinthH: 4,
      depthBias: 0.03,
    );
    final sx0 = outer + dir * 8;
    final sx1 = outer + dir * benchW;
    final seatRect = Rect.fromLTRB(
      math.min(sx0, sx1),
      rect.top + 3,
      math.max(sx0, sx1),
      rect.bottom - 3,
    );
    _addRectBlock(
      items,
      f,
      seatRect,
      14,
      27,
      seatCol,
      topColor: seatLight,
      cornice: _tone(seatCol, -0.15),
      corniceH: 3,
      plinth: dark,
      plinthH: 4,
      depthBias: 0.06,
    );
  }
  // Table between the benches with a central pedestal.
  final tL = rect.left + benchW + 5;
  final tR = rect.right - benchW - 5;
  if (tR - tL > 10) {
    final top = Rect.fromLTRB(tL, rect.top + 7, tR, rect.bottom - 7);
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: top.center,
        width: math.min(10.0, top.width * 0.22),
        height: top.height * 0.42,
      ),
      0,
      30,
      dark,
      topColor: _tone(dark, 0.16),
      plinth: _tone(dark, -0.2),
      plinthH: 4,
      depthBias: 0.04,
    );
    _addRectBlock(
      items,
      f,
      top,
      30,
      36,
      light,
      topColor: _mix(light, Colors.white, 0.18),
      cornice: light,
      corniceH: 3,
      depthBias: 0.07,
    );
  }
  return 44;
}

// ---------------------------------------------------------------------------
// Tables, desks, counters, TV and kitchen
// ---------------------------------------------------------------------------

double _addInteriorTv(List<_Item> items, _Frame f, Rect rect, Color body) {
  final dark = _tone(body, -0.25);
  final wood = _mix(const Color(0xFF5E4330), body, 0.3);
  final lightWood = _tone(wood, 0.16);
  final glass = f.windowsLit
      ? const Color(0xFF3A5F8A)
      : const Color(0xFF18263B);
  final glassHi = f.windowsLit
      ? const Color(0xFF8BC0EE)
      : const Color(0xFF36577C);
  List<_Panel> screenPanels(double screenLen) => <_Panel>[
    _Panel(u: 6, z: 27, w: screenLen - 12, h: 27, color: glass, bias: 0.1),
    _Panel(
      u: screenLen * 0.14,
      z: 30,
      w: screenLen * 0.08,
      h: 21,
      color: glassHi.withValues(alpha: 0.5),
      bias: 0.12,
    ),
    _Panel(
      u: screenLen * 0.24,
      z: 30,
      w: screenLen * 0.03,
      h: 21,
      color: glassHi.withValues(alpha: 0.35),
      bias: 0.12,
    ),
    // Small status LED under the screen.
    _Panel(
      u: screenLen * 0.5 - 3,
      z: 23.5,
      w: 6,
      h: 1.6,
      color: const Color(0xFF7AFFB0),
      bias: 0.12,
    ),
  ];

  // A footprint that runs along the y axis is a media console against a side
  // wall (the home TV): the cabinet hugs the wall on the left and the screen
  // faces east into the room.
  if (rect.height > rect.width * 1.3) {
    final consoleD = math.min(rect.width * 0.66, 40.0);
    final con = Rect.fromLTRB(
      rect.left + 2,
      rect.top + 4,
      rect.left + 2 + consoleD,
      rect.bottom - 4,
    );
    final consolePanels = _cabinetDoorPanels(
      con.height,
      body: wood,
      z0: 4,
      z1: 17,
      bays: con.height > 120 ? 3 : 2,
      handleColor: const Color(0xFFD9C7A6),
    );
    _addRectBlock(
      items,
      f,
      con,
      0,
      22,
      wood,
      topColor: lightWood,
      cornice: lightWood,
      corniceH: 3,
      plinth: _tone(wood, -0.3),
      plinthH: 4,
      panels: {_BoxSide.front: consolePanels},
    );
    final screenLen = math.min(con.height * 0.82, 168.0);
    final centerY = con.center.dy;
    // TV neck and bezel facing east into the room.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(con.right - 6, centerY),
        width: 10,
        height: 20,
      ),
      22,
      26,
      dark,
      topColor: _tone(body, 0.1),
      depthBias: 0.03,
    );
    final bezel = Rect.fromCenter(
      center: Offset(con.right - 2, centerY),
      width: 11,
      height: screenLen,
    );
    _addRectBlock(
      items,
      f,
      bezel,
      22,
      58,
      dark,
      topColor: _tone(body, 0.12),
      cornice: _tone(body, 0.06),
      corniceH: 2.5,
      panels: {_BoxSide.front: screenPanels(screenLen)},
      depthBias: 0.04,
    );
    return 58;
  }

  final consoleD = math.min(rect.height * 0.42, 54.0);
  final con = Rect.fromLTRB(
    rect.left + 4,
    rect.top + 2,
    rect.right - 4,
    rect.top + 2 + consoleD,
  );
  // Media console doors.
  final consolePanels = _cabinetDoorPanels(
    con.width,
    body: wood,
    z0: 4,
    z1: 17,
    bays: con.width > 120 ? 2 : 1,
    handleColor: const Color(0xFFD9C7A6),
  );
  _addRectBlock(
    items,
    f,
    con,
    0,
    22,
    wood,
    topColor: lightWood,
    cornice: lightWood,
    corniceH: 3,
    plinth: _tone(wood, -0.3),
    plinthH: 4,
    panels: {_BoxSide.right: consolePanels, _BoxSide.left: consolePanels},
  );
  // TV neck and bezel facing south into the room.
  final screenW = math.min(rect.width * 0.86, 168.0);
  final centerX = con.center.dx;
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(centerX, con.top + 15),
      width: 20,
      height: 10,
    ),
    22,
    26,
    dark,
    topColor: _tone(body, 0.1),
    depthBias: 0.03,
  );
  final bezel = Rect.fromCenter(
    center: Offset(centerX, con.top + 13),
    width: screenW,
    height: 11,
  );
  final panels = screenPanels(screenW);
  _addRectBlock(
    items,
    f,
    bezel,
    22,
    58,
    dark,
    topColor: _tone(body, 0.12),
    cornice: _tone(body, 0.06),
    corniceH: 2.5,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
    depthBias: 0.04,
  );
  return 58;
}

double _addInteriorKitchen(List<_Item> items, _Frame f, Rect rect, Color body) {
  final cab = _mix(body, const Color(0xFFE6DFD1), 0.55);
  final cabDark = _tone(cab, -0.2);
  final cabLight = _tone(cab, 0.16);
  final stone = const Color(0xFFB9B1A4);
  final stoneLight = _tone(stone, 0.2);
  final depth = math.min(54.0, rect.height * 0.34);
  final sideW = math.min(52.0, rect.width * 0.3);
  const baseH = 36.0;
  const topH = 42.0;
  final handle = const Color(0xFF9AA2AA);

  // Back run along the north edge.
  final runRect = Rect.fromLTRB(
    rect.left,
    rect.top,
    rect.right,
    rect.top + depth,
  );
  final runPanels = _cabinetDoorPanels(
    runRect.width,
    body: cab,
    z0: 5,
    z1: baseH - 4,
    bays: math.max(3, (runRect.width / 44).round()),
    handleColor: handle,
  );
  _addRectBlock(
    items,
    f,
    runRect,
    0,
    baseH,
    cab,
    topColor: cabLight,
    cornice: cabLight,
    corniceH: 3,
    plinth: cabDark,
    plinthH: 6,
    panels: {_BoxSide.right: runPanels, _BoxSide.left: runPanels},
  );
  final runTop = Rect.fromLTRB(
    rect.left - 2,
    rect.top - 1,
    rect.right + 2,
    rect.top + depth + 3,
  );
  _addRectBlock(
    items,
    f,
    runTop,
    baseH,
    topH,
    stone,
    topColor: stoneLight,
    cornice: stoneLight,
    corniceH: 2.5,
    depthBias: 0.03,
  );

  // Return run along the left edge.
  final retTopY = rect.top + depth;
  if (rect.bottom - retTopY > 26) {
    final retRect = Rect.fromLTRB(
      rect.left,
      retTopY,
      rect.left + sideW,
      rect.bottom,
    );
    final retPanels = _cabinetDoorPanels(
      retRect.height,
      body: cab,
      z0: 5,
      z1: baseH - 4,
      bays: math.max(2, (retRect.height / 44).round()),
      handleColor: handle,
    );
    _addRectBlock(
      items,
      f,
      retRect,
      0,
      baseH,
      cab,
      topColor: cabLight,
      cornice: cabLight,
      corniceH: 3,
      plinth: cabDark,
      plinthH: 6,
      panels: {_BoxSide.front: retPanels, _BoxSide.back: retPanels},
    );
    final retTop = Rect.fromLTRB(
      rect.left - 2,
      retTopY - 1,
      rect.left + sideW + 3,
      rect.bottom + 2,
    );
    _addRectBlock(
      items,
      f,
      retTop,
      baseH,
      topH,
      stone,
      topColor: stoneLight,
      cornice: stoneLight,
      corniceH: 2.5,
      depthBias: 0.04,
    );
    // Cooktop on the return.
    final cookW = retTop.width * 0.72;
    final cookRect = Rect.fromCenter(
      center: Offset(retTop.center.dx, retTop.top + (retTop.height) * 0.55),
      width: cookW,
      height: math.min(40.0, retTop.height * 0.42),
    );
    _addRectBlock(
      items,
      f,
      cookRect,
      topH,
      topH + 1.4,
      const Color(0xFF1D2126),
      topColor: const Color(0xFF2B3037),
      cornice: const Color(0xFF474E56),
      corniceH: 1,
      depthBias: 0.08,
    );
    for (var i = 0; i < 4; i++) {
      final bx = cookRect.left + cookRect.width * (i.isEven ? 0.28 : 0.72);
      final by = cookRect.top + cookRect.height * (i < 2 ? 0.28 : 0.72);
      _addGroundDisc(
        items,
        f,
        cx: bx,
        cy: by,
        radius: math.min(cookRect.width, cookRect.height) * 0.16,
        z: topH + 1.8,
        color: const Color(0xFF3C434B),
        bias: 0.12,
      );
      _addGroundDisc(
        items,
        f,
        cx: bx,
        cy: by,
        radius: math.min(cookRect.width, cookRect.height) * 0.09,
        z: topH + 2.0,
        color: const Color(0xFF6A3A2A),
        bias: 0.14,
      );
    }
  }

  // Sink on the back run.
  final sinkW = math.min(runTop.width * 0.26, 46.0);
  final sinkRect = Rect.fromCenter(
    center: Offset(runTop.left + runTop.width * 0.7, runTop.center.dy),
    width: sinkW,
    height: math.min(runTop.height * 0.62, 30.0),
  );
  _addRectBlock(
    items,
    f,
    sinkRect,
    topH,
    topH + 1.6,
    const Color(0xFF9FA8AF),
    topColor: const Color(0xFFC6CDD2),
    cornice: const Color(0xFFDCE2E6),
    corniceH: 1.2,
    depthBias: 0.08,
  );
  _addRectBlock(
    items,
    f,
    _insetRect(sinkRect, 4, 4),
    topH + 1.6,
    topH + 2.0,
    const Color(0xFF4D606C),
    topColor: const Color(0xFF5F7A8A),
    depthBias: 0.1,
  );
  // Faucet: riser and spout.
  final fx = sinkRect.center.dx;
  final fy = sinkRect.top - 3;
  _addCylinder(
    items,
    f,
    cx: fx,
    cy: fy,
    radius: 1.8,
    z0: topH,
    z1: topH + 15,
    color: const Color(0xFFB4BCC2),
    topColor: const Color(0xFFD8DEE2),
    segments: 8,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(fx - 1.6, fy - 2, fx + 1.6, fy + 9),
    topH + 13,
    topH + 15.5,
    const Color(0xFFB4BCC2),
    topColor: const Color(0xFFD8DEE2),
    depthBias: 0.05,
  );

  // Backsplash between counter and upper cabinets.
  final splash = Rect.fromLTRB(
    rect.left + 6,
    rect.top,
    rect.right - 6,
    rect.top + 4,
  );
  _addRectBlock(
    items,
    f,
    splash,
    topH,
    66,
    const Color(0xFFE4E1D8),
    topColor: const Color(0xFFF3F0E8),
    finish: _WallFinish.tile,
  );

  // Upper cabinets along the north wall.
  final upRect = Rect.fromLTRB(
    rect.left + 4,
    rect.top,
    rect.right - 4,
    rect.top + 26,
  );
  final upPanels = _cabinetDoorPanels(
    upRect.width,
    body: _tone(cab, -0.04),
    z0: 70,
    z1: 90,
    bays: math.max(3, (upRect.width / 44).round()),
    handleColor: handle,
  );
  _addRectBlock(
    items,
    f,
    upRect,
    66,
    94,
    _tone(cab, -0.04),
    topColor: cabLight,
    cornice: cabLight,
    corniceH: 3,
    plinth: cabDark,
    plinthH: 2,
    panels: {_BoxSide.right: upPanels, _BoxSide.left: upPanels},
    depthBias: 0.02,
  );
  _addUnderside(items, f, upRect, 66, cabDark, bias: 0.04);
  return 94;
}

double _addInteriorTableLike(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final isDisplay = label.contains('NEW ARRIVALS');
  final isCounter =
      label.contains('COUNTER') ||
      label.contains('CHECKOUT') ||
      label.contains('TELLER') ||
      label.contains('RECEPTION') ||
      label.contains('CONSULTATION') ||
      label.contains('PHARMACY') ||
      label.contains('ESPRESSO') ||
      label.contains('BOOK ORDERS');
  final isDesk =
      label.contains('DESK') ||
      label.contains('TEACHER') ||
      label.contains('BLOTTER');
  final wood = _propWood(body);
  final dark = _tone(wood, -0.28);
  final light = _tone(wood, 0.18);
  final topCol = _mix(body, const Color(0xFFF2E7D5), 0.24);

  if (isCounter) {
    // Service counter: panelled cabinet body and overhanging top.
    final base = _insetRect(rect, 2, 2);
    final panels = _cabinetDoorPanels(
      base.width,
      body: wood,
      z0: 5,
      z1: 27,
      bays: math.max(2, (base.width / 42).round()),
      handleColor: const Color(0xFFD9C7A6),
    );
    final sidePanels = base.height > 44
        ? _cabinetDoorPanels(
            base.height,
            body: wood,
            z0: 5,
            z1: 27,
            bays: 1,
            handleColor: const Color(0xFFD9C7A6),
          )
        : const <_Panel>[];
    _addRectBlock(
      items,
      f,
      base,
      0,
      32,
      wood,
      topColor: light,
      cornice: light,
      corniceH: 3,
      plinth: dark,
      plinthH: 6,
      panels: {
        _BoxSide.right: panels,
        _BoxSide.left: panels,
        _BoxSide.front: sidePanels,
        _BoxSide.back: sidePanels,
      },
    );
    final top = Rect.fromLTRB(
      rect.left - 4,
      rect.top - 3,
      rect.right + 4,
      rect.bottom + 3,
    );
    _addRectBlock(
      items,
      f,
      top,
      32,
      39,
      topCol,
      topColor: _mix(topCol, Colors.white, 0.22),
      cornice: _mix(topCol, Colors.white, 0.32),
      corniceH: 3,
      depthBias: 0.04,
    );
    return 39;
  }

  if (isDesk) {
    final top = Rect.fromLTRB(
      rect.left - 2,
      rect.top - 2,
      rect.right + 2,
      rect.bottom + 2,
    );
    // Drawer pedestal on the right under the top.
    final pedW = math.min(36.0, rect.width * 0.34);
    final ped = Rect.fromLTRB(
      rect.right - pedW - 6,
      rect.top + 9,
      rect.right - 6,
      rect.bottom - 6,
    );
    if (ped.width > 10 && ped.height > 8) {
      final drawerPanels = <_Panel>[
        for (var i = 0; i < 3; i++)
          _Panel(
            u: 3,
            z: 3.0 + i * 8.2,
            w: ped.width - 6,
            h: 6.4,
            color: _tone(wood, -0.07),
            bias: 0.08,
          ),
      ];
      _addRectBlock(
        items,
        f,
        ped,
        0,
        27,
        _tone(wood, -0.1),
        topColor: light,
        cornice: light,
        corniceH: 2,
        plinth: dark,
        plinthH: 4,
        panels: {_BoxSide.right: drawerPanels, _BoxSide.left: drawerPanels},
        depthBias: 0.02,
      );
    }
    // Legs on the open side.
    for (final cx in [rect.left + 7, rect.left + rect.width * 0.48]) {
      for (final cy in [rect.top + 9, rect.bottom - 9]) {
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(center: Offset(cx, cy), width: 6, height: 6),
          0,
          28,
          _tone(wood, -0.08),
          topColor: light,
          plinth: dark,
          plinthH: 3,
        );
      }
    }
    // Modesty panel along the north edge.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        rect.left + 8,
        rect.top + 8,
        rect.right - pedW - 8,
        rect.top + 12,
      ),
      10,
      28,
      _tone(wood, -0.16),
      topColor: _tone(wood, -0.06),
      depthBias: 0.02,
    );
    _addRectBlock(
      items,
      f,
      top,
      28,
      35,
      wood,
      topColor: _mix(topCol, Colors.white, 0.15),
      cornice: light,
      corniceH: 2.5,
      depthBias: 0.05,
    );
    if (label.contains('BLOTTER')) {
      // Open ledger on the desk top.
      final book = Rect.fromCenter(
        center: Offset(rect.center.dx, rect.center.dy),
        width: math.min(rect.width * 0.52, 64.0),
        height: math.min(rect.height * 0.42, 46.0),
      );
      _addRectBlock(
        items,
        f,
        book,
        35,
        36.5,
        const Color(0xFF4A3525),
        topColor: const Color(0xFF5E4330),
        depthBias: 0.1,
      );
      _addRectBlock(
        items,
        f,
        _insetRect(book, 3, 3),
        36.5,
        38,
        const Color(0xFFF4EEDC),
        topColor: Colors.white,
        depthBias: 0.12,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: book.center, width: 2, height: book.height - 6),
        38,
        38.5,
        const Color(0xFFB8AD97),
        depthBias: 0.14,
      );
      return 39;
    }
    return 35;
  }

  // Dining / display table: top slab, apron and four legs.
  final top = Rect.fromLTRB(
    rect.left - 3,
    rect.top - 3,
    rect.right + 3,
    rect.bottom + 3,
  );
  _addRectBlock(
    items,
    f,
    _insetRect(rect, 8, 8),
    22,
    29,
    _tone(wood, -0.2),
    topColor: _tone(wood, -0.08),
    cornice: light,
    corniceH: 2,
    depthBias: 0.01,
  );
  final alongY = rect.height >= rect.width;
  final legXs = alongY
      ? [rect.left + 8, rect.right - 8]
      : [rect.left + 8, rect.center.dx, rect.right - 8];
  final legYs = alongY
      ? [rect.top + 8, rect.center.dy, rect.bottom - 8]
      : [rect.top + 8, rect.bottom - 8];
  for (final lx in legXs) {
    for (final ly in legYs) {
      if (lx != rect.left + 8 &&
          lx != rect.right - 8 &&
          ly != rect.top + 8 &&
          ly != rect.bottom - 8) {
        continue;
      }
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(lx, ly), width: 8, height: 8),
        0,
        29,
        _tone(wood, -0.1),
        topColor: light,
        plinth: dark,
        plinthH: 3,
        depthBias: 0.02,
      );
    }
  }
  _addRectBlock(
    items,
    f,
    top,
    29,
    36,
    wood,
    topColor: _mix(topCol, Colors.white, 0.12),
    cornice: light,
    corniceH: 2.5,
    depthBias: 0.05,
  );
  if (isDisplay) {
    // Stacks of new books on the display table.
    final rnd = math.Random(_propSeed(prop));
    for (var i = 0; i < 4; i++) {
      final col = _shelfItemColor(rnd);
      final bx = rect.left + rect.width * (0.22 + (i % 2) * 0.4);
      final by = rect.top + rect.height * (0.3 + (i ~/ 2) * 0.36);
      final stack = 1 + rnd.nextInt(2);
      for (var s = 0; s < stack; s++) {
        final z0 = 36.0 + s * 3.6;
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(
            center: Offset(bx, by),
            width: 24.0 + rnd.nextDouble() * 4,
            height: 17.0 + rnd.nextDouble() * 3,
          ),
          z0,
          z0 + 3.2,
          _tone(col, -0.1),
          topColor: _mix(col, Colors.white, 0.28),
          cornice: _tone(col, 0.08),
          corniceH: 1,
          depthBias: 0.08 + s * 0.01,
        );
      }
    }
    return 43;
  }
  return 36;
}

double _addInteriorWorkbench(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  final steel = _mix(body, const Color(0xFF9AA2AA), 0.35);
  // Heavy legs.
  for (final lx in [rect.left + 9, rect.right - 9]) {
    for (final ly in [rect.top + 10, rect.bottom - 12]) {
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(lx, ly), width: 10, height: 10),
        0,
        34,
        _tone(wood, -0.12),
        topColor: light,
        cornice: light,
        corniceH: 2,
        plinth: dark,
        plinthH: 4,
      );
    }
  }
  // Lower shelf.
  _addRectBlock(
    items,
    f,
    _insetRect(rect, 10, 10),
    10,
    15,
    _tone(wood, -0.18),
    topColor: _tone(wood, -0.05),
    cornice: light,
    corniceH: 2,
    depthBias: 0.03,
  );
  // Thick worktop with an overhang.
  final top = Rect.fromLTRB(
    rect.left - 3,
    rect.top - 2,
    rect.right + 3,
    rect.bottom + 4,
  );
  _addRectBlock(
    items,
    f,
    top,
    34,
    41,
    wood,
    topColor: _mix(light, Colors.white, 0.2),
    cornice: light,
    corniceH: 3,
    depthBias: 0.05,
  );
  // Pegboard back with tool silhouettes.
  final boardRect = Rect.fromLTRB(
    rect.left + 4,
    rect.top,
    rect.right - 4,
    rect.top + 6,
  );
  final faceLen = boardRect.width;
  final toolPanels = <_Panel>[
    _Panel(
      u: 4,
      z: 44,
      w: faceLen - 8,
      h: 32,
      color: _tone(wood, 0.2),
      bias: 0.03,
    ),
    _Panel(
      u: faceLen * 0.1,
      z: 54,
      w: 4,
      h: 16,
      color: const Color(0xFF8A949C),
      bias: 0.08,
    ),
    _Panel(
      u: faceLen * 0.2,
      z: 62,
      w: 10,
      h: 5,
      color: const Color(0xFF39424A),
      bias: 0.08,
    ),
    _Panel(
      u: faceLen * 0.42,
      z: 50,
      w: 5,
      h: 20,
      color: const Color(0xFFC9803A),
      bias: 0.08,
    ),
    _Panel(
      u: faceLen * 0.62,
      z: 56,
      w: 12,
      h: 4,
      color: const Color(0xFF8A949C),
      bias: 0.08,
    ),
    _Panel(u: faceLen * 0.78, z: 48, w: 7, h: 22, color: steel, bias: 0.08),
  ];
  _addRectBlock(
    items,
    f,
    boardRect,
    41,
    80,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 2,
    panels: {_BoxSide.right: toolPanels, _BoxSide.left: toolPanels},
    depthBias: 0.02,
  );
  return 80;
}

double _addInteriorComputers(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final deskCol = _mix(const Color(0xFF7A5A3A), body, 0.35);
  final deskDark = _tone(deskCol, -0.3);
  final dark = _tone(body, -0.08);
  const deskH = 28.0;
  _addRectBlock(
    items,
    f,
    rect,
    0,
    deskH,
    deskCol,
    topColor: _tone(deskCol, 0.18),
    cornice: _tone(deskCol, 0.16),
    corniceH: 3,
    plinth: deskDark,
    plinthH: 5,
  );
  final n = math.max(2, (rect.width / 58).floor());
  final mw = rect.width / n;
  for (var i = 0; i < n; i++) {
    final cx = rect.left + mw * (i + 0.5);
    final cy = rect.center.dy;
    final monW = math.min(mw * 0.62, 46.0);
    final monRect = Rect.fromLTRB(cx - monW / 2, cy - 4, cx + monW / 2, cy + 8);
    final screen = f.windowsLit
        ? const Color(0xFF4E7FA8)
        : const Color(0xFF5DB6DC);
    final panels = <_Panel>[
      _Panel(u: 4, z: 31, w: monW - 8, h: 17, color: screen, bias: 0.1),
      _Panel(
        u: 6,
        z: 34,
        w: monW * 0.18,
        h: 11,
        color: Colors.white.withValues(alpha: 0.25),
        bias: 0.12,
      ),
    ];
    _addRectBlock(
      items,
      f,
      monRect,
      deskH,
      53,
      dark,
      topColor: _tone(body, 0.16),
      cornice: _tone(body, 0.1),
      corniceH: 2.5,
      panels: {_BoxSide.right: panels, _BoxSide.left: panels},
      depthBias: 0.04,
    );
    // Keyboard slab and mouse nub.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(cx - 4, rect.bottom - 12),
        width: monW * 0.72,
        height: 10,
      ),
      deskH,
      deskH + 2.4,
      _tone(body, 0.14),
      topColor: _tone(body, 0.26),
      cornice: _tone(body, 0.1),
      corniceH: 1.2,
      depthBias: 0.09,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(cx + monW * 0.36, rect.bottom - 12),
        width: 6,
        height: 8,
      ),
      deskH,
      deskH + 2.8,
      _tone(body, 0.14),
      topColor: _tone(body, 0.26),
      depthBias: 0.09,
    );
  }
  return 53;
}

double _addInteriorPhone(List<_Item> items, _Frame f, Rect rect, Color body) {
  final metal = _tone(body, 0.08);
  final dark = _tone(body, -0.3);
  final light = _tone(body, 0.26);
  // Pedestal stand.
  final stand = _insetRect(rect, rect.width * 0.26, rect.height * 0.2);
  _addRectBlock(
    items,
    f,
    stand,
    0,
    28,
    _mix(body, const Color(0xFF7A5A3A), 0.35),
    topColor: light,
    cornice: light,
    corniceH: 2.5,
    plinth: dark,
    plinthH: 4,
  );
  // Phone body.
  final box = _insetRect(rect, 5, rect.height * 0.14);
  final faceLen = box.width;
  final panels = <_Panel>[
    // Handset cradle on the left.
    _Panel(
      u: faceLen * 0.12,
      z: 31,
      w: faceLen * 0.2,
      h: 28,
      color: dark,
      bias: 0.08,
    ),
    _Panel(
      u: faceLen * 0.15,
      z: 34,
      w: faceLen * 0.14,
      h: 22,
      color: _tone(body, -0.12),
      bias: 0.1,
    ),
    // Keypad grid.
    for (var r = 0; r < 3; r++)
      for (var c = 0; c < 3; c++)
        _Panel(
          u: faceLen * 0.46 + c * faceLen * 0.15,
          z: 33 + r * 7.5,
          w: faceLen * 0.1,
          h: 4.5,
          color: _mix(body, const Color(0xFFE8E2D0), 0.55),
          bias: 0.1,
        ),
    // Coin slot strip near the top.
    _Panel(
      u: faceLen * 0.44,
      z: 56,
      w: faceLen * 0.44,
      h: 3,
      color: const Color(0xFF1C2024),
      bias: 0.1,
    ),
  ];
  _addRectBlock(
    items,
    f,
    box,
    28,
    64,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 4,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
    depthBias: 0.04,
  );
  return 64;
}

double _addInteriorArcade(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  InteriorProp prop,
) {
  final shell = _tone(body, -0.1);
  final dark = _tone(body, -0.36);
  final light = _tone(body, 0.2);
  final rnd = math.Random(_propSeed(prop));
  final n = rect.width > 130 ? 2 : 1;
  const gap = 5.0;
  final mw = (rect.width - gap * (n - 1)) / n;
  for (var i = 0; i < n; i++) {
    final r = Rect.fromLTWH(
      rect.left + i * (mw + gap),
      rect.top,
      mw,
      rect.height,
    );
    final faceLen = mw;
    final accent = _shelfItemColor(rnd);
    final accent2 = _shelfItemColor(rnd);
    final panels = <_Panel>[
      // Marquee band on top.
      _Panel(u: 4, z: 76, w: faceLen - 8, h: 10, color: accent, bias: 0.08),
      _Panel(
        u: 8,
        z: 78,
        w: faceLen - 16,
        h: 5,
        color: _mix(accent, Colors.white, 0.45),
        bias: 0.1,
      ),
      // Angled screen.
      _Panel(
        u: 7,
        z: 48,
        w: faceLen - 14,
        h: 24,
        color: const Color(0xFF111A26),
        bias: 0.08,
      ),
      _Panel(u: 10, z: 51, w: faceLen - 20, h: 18, color: accent2, bias: 0.1),
      // Control deck.
      _Panel(u: 5, z: 40, w: faceLen - 10, h: 6, color: dark, bias: 0.09),
      _Panel(u: faceLen * 0.2, z: 42, w: 5, h: 3, color: accent, bias: 0.11),
      _Panel(
        u: faceLen * 0.65,
        z: 42,
        w: 4,
        h: 3,
        color: _shelfItemColor(rnd),
        bias: 0.11,
      ),
      // Lower cabinet art panel.
      _Panel(
        u: 7,
        z: 9,
        w: faceLen - 14,
        h: 26,
        color: _tone(body, 0.08),
        bias: 0.07,
      ),
      _Panel(
        u: 11,
        z: 13,
        w: faceLen - 22,
        h: 18,
        color: _mix(accent, body, 0.45),
        bias: 0.09,
      ),
    ];
    _addRectBlock(
      items,
      f,
      r,
      0,
      88,
      shell,
      topColor: light,
      cornice: accent,
      corniceH: 4,
      plinth: dark,
      plinthH: 7,
      panels: {_BoxSide.right: panels, _BoxSide.left: panels},
      depthBias: 0.02 * i,
    );
  }
  return 88;
}

double _addInteriorGym(List<_Item> items, _Frame f, Rect rect, Color body) {
  final metal = _tone(body, 0.08);
  final dark = _tone(body, -0.36);
  final light = _tone(body, 0.24);
  const belt = Color(0xFF262A2E);
  final deck = Rect.fromLTRB(
    rect.left + 4,
    rect.top + 16,
    rect.right - 4,
    rect.bottom - 6,
  );
  // Running deck and belt.
  _addRectBlock(
    items,
    f,
    deck,
    0,
    9,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 2.5,
    plinth: dark,
    plinthH: 4,
  );
  _addRectBlock(
    items,
    f,
    _insetRect(deck, 8, 6),
    9,
    10.5,
    belt,
    topColor: belt,
    cornice: _tone(belt, 0.15),
    corniceH: 1,
    depthBias: 0.06,
  );
  // Uprights at the front (north) edge.
  for (final fx in [rect.left + 12, rect.right - 12]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(fx, rect.top + 12), width: 6, height: 6),
      8,
      56,
      metal,
      topColor: light,
      plinth: dark,
      plinthH: 3,
      depthBias: 0.03,
    );
  }
  // Handrail and console.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left + 6, rect.top + 9, rect.right - 6, rect.top + 15),
    48,
    54,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 2,
    depthBias: 0.05,
  );
  final con = Rect.fromLTRB(
    rect.center.dx - 22,
    rect.top + 4,
    rect.center.dx + 22,
    rect.top + 10,
  );
  final panels = <_Panel>[
    _Panel(
      u: 5,
      z: 48,
      w: 34,
      h: 12,
      color: const Color(0xFF6BC7E8),
      bias: 0.1,
    ),
    _Panel(
      u: 8,
      z: 51,
      w: 10,
      h: 6,
      color: Colors.white.withValues(alpha: 0.3),
      bias: 0.12,
    ),
  ];
  _addRectBlock(
    items,
    f,
    con,
    42,
    64,
    dark,
    topColor: light,
    cornice: light,
    corniceH: 2.5,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
    depthBias: 0.05,
  );
  return 64;
}

double _addInteriorLostFound(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  InteriorProp prop,
) {
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  final slats = <_Panel>[
    for (var i = 0; i < 4; i++)
      _Panel(
        u: 3,
        z: 4.0 + i * 6.5,
        w: rect.width - 6,
        h: 4.6,
        color: _tone(wood, i.isEven ? 0.06 : -0.08),
        bias: 0.06,
      ),
  ];
  _addRectBlock(
    items,
    f,
    rect,
    0,
    32,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    panels: {_BoxSide.right: slats, _BoxSide.left: slats},
  );
  // A few misplaced items poking out of the crate.
  final rnd = math.Random(_propSeed(prop));
  for (var i = 0; i < 4; i++) {
    final col = _shelfItemColor(rnd);
    final r = Rect.fromCenter(
      center: Offset(
        rect.left + rect.width * (0.2 + i * 0.2),
        rect.center.dy + (i.isEven ? -3 : 4),
      ),
      width: 14 + rnd.nextDouble() * 8,
      height: 10 + rnd.nextDouble() * 6,
    );
    _addRectBlock(
      items,
      f,
      r,
      32,
      36 + rnd.nextDouble() * 8,
      col,
      topColor: _tone(col, 0.26),
      cornice: _tone(col, 0.14),
      corniceH: 2,
      depthBias: 0.08 + i * 0.01,
    );
  }
  return 44;
}

double _addInteriorClothingRack(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final metal = _mix(body, const Color(0xFF9AA3AB), 0.55);
  final dark = _tone(metal, -0.32);
  final light = _tone(metal, 0.24);
  final cy = rect.center.dy;
  const top = 78.0;
  final footLen = math.min(rect.height * 0.72, 56.0);
  // Two T-shaped feet with upright posts.
  for (final px in [rect.left + 8, rect.right - 8]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, cy), width: 5, height: footLen),
      0,
      4,
      metal,
      topColor: light,
      cornice: light,
      corniceH: 1.5,
      plinth: dark,
      plinthH: 2,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, cy), width: 4, height: 4),
      4,
      top,
      metal,
      topColor: light,
      plinth: dark,
      plinthH: 3,
      depthBias: 0.02,
    );
  }
  // Top hanging rail.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(rect.left + 5, cy - 1.6, rect.right - 5, cy + 1.6),
    top - 3,
    top,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 1.5,
    depthBias: 0.04,
  );
  // Hanging garments: alternating colours and lengths on little hangers.
  final span = rect.width - 34;
  final count = math.max(3, (span / 17).floor());
  final gap = span / count;
  for (var i = 0; i < count; i++) {
    final gx = rect.left + 17 + gap * (i + 0.5);
    final col = _itemAccentColors[i % _itemAccentColors.length];
    final len = 34.0 - (i % 3) * 4.0;
    final gw = math.min(gap * 0.74, 11.0);
    // Hook and shoulder bar.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(gx, cy), width: 2.0, height: 2.0),
      top - 8,
      top - 4,
      dark,
      topColor: light,
      depthBias: 0.03,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(gx, cy),
        width: math.min(gap * 0.82, 13.0),
        height: 3.2,
      ),
      top - 12,
      top - 8,
      _tone(col, -0.1),
      topColor: _mix(col, Colors.white, 0.25),
      cornice: _mix(col, Colors.white, 0.3),
      corniceH: 1.5,
      depthBias: 0.05,
    );
    // Garment body.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(gx, cy), width: gw, height: 4.4),
      top - 12 - len,
      top - 9,
      col,
      topColor: _mix(col, Colors.white, 0.2),
      cornice: _mix(col, Colors.white, 0.3),
      corniceH: 1.5,
      plinth: _tone(col, -0.22),
      plinthH: 2,
      depthBias: 0.06,
    );
  }
  return top;
}

double _addInteriorProduce(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  InteriorProp prop,
) {
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  // Market table.
  _addRectBlock(
    items,
    f,
    rect,
    0,
    34,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
  );
  final slab = Rect.fromLTRB(
    rect.left - 2,
    rect.top - 2,
    rect.right + 2,
    rect.bottom + 2,
  );
  _addRectBlock(
    items,
    f,
    slab,
    34,
    38,
    _mix(wood, const Color(0xFFEADCC4), 0.32),
    topColor: _mix(wood, const Color(0xFFF4EAD8), 0.45),
    cornice: light,
    corniceH: 2,
    depthBias: 0.04,
  );
  // Three wooden crates of fruit and vegetables.
  const crates = 3;
  const gap = 4.0;
  final cw = (rect.width - 8 - gap * (crates - 1)) / crates;
  final crateD = math.max(rect.height - 16, 16.0);
  const fruitCols = [
    [Color(0xFFD9433F), Color(0xFFE85D4A), Color(0xFFC73636)],
    [Color(0xFF6FA54A), Color(0xFF8DBB57), Color(0xFF5C8F3E)],
    [Color(0xFFF2A03D), Color(0xFFF6BF52), Color(0xFFE88A2E)],
  ];
  final rnd = math.Random(_propSeed(prop));
  for (var i = 0; i < crates; i++) {
    final c = Rect.fromLTWH(
      rect.left + 4 + i * (cw + gap),
      rect.top + 8,
      cw,
      crateD,
    );
    _addRectBlock(
      items,
      f,
      c,
      38,
      48,
      _tone(wood, 0.08),
      topColor: light,
      cornice: light,
      corniceH: 2,
      plinth: dark,
      plinthH: 3,
      panels: {
        _BoxSide.right: [
          _Panel(
            u: 2,
            z: 41,
            w: cw - 4,
            h: 1.8,
            color: _tone(wood, -0.2),
            bias: 0.06,
          ),
        ],
      },
      depthBias: 0.05,
    );
    final cols = fruitCols[i];
    final fx = [0.28, 0.5, 0.72];
    final fy = [0.3, 0.68];
    final r = (math.min(cw / 4.4, crateD / 3.2)).clamp(3.5, 7.5);
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 3; col++) {
        final col2 = cols[(row + col) % cols.length];
        _addSphere(
          items,
          f,
          c.left + cw * fx[col] + (rnd.nextDouble() - 0.5) * 1.5,
          c.top + crateD * fy[row],
          50 + r,
          r * (0.9 + rnd.nextDouble() * 0.2),
          col2,
          highlight: 0.65,
        );
      }
    }
  }
  return 58;
}

double _addInteriorTackle(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  InteriorProp prop,
) {
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  final panels = _cabinetDoorPanels(
    rect.width,
    body: wood,
    z0: 5,
    z1: 29,
    bays: math.max(2, (rect.width / 48).round()),
    handleColor: const Color(0xFFD9C7A6),
  );
  _addRectBlock(
    items,
    f,
    rect,
    0,
    34,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  final slab = Rect.fromLTRB(
    rect.left - 2,
    rect.top - 2,
    rect.right + 2,
    rect.bottom + 2,
  );
  _addRectBlock(
    items,
    f,
    slab,
    34,
    38,
    _mix(body, const Color(0xFFEADCC4), 0.3),
    topColor: _mix(body, const Color(0xFFF4EAD8), 0.42),
    cornice: light,
    corniceH: 2,
    depthBias: 0.04,
  );
  // Stacked tackle boxes on the counter.
  const boxCols = [Color(0xFF3F7CAC), Color(0xFFC75146), Color(0xFF4E8A5A)];
  final bw = math.min(rect.width / 4.6, 26.0);
  for (var i = 0; i < 3; i++) {
    final bx = rect.left + rect.width * (0.18 + i * 0.3);
    final col = boxCols[i];
    final box = Rect.fromCenter(
      center: Offset(bx, rect.center.dy + (i == 1 ? -4 : 2)),
      width: bw,
      height: math.max(rect.height * 0.3, 12.0),
    );
    _addRectBlock(
      items,
      f,
      box,
      38,
      50,
      col,
      topColor: _mix(col, Colors.white, 0.2),
      cornice: _mix(col, Colors.white, 0.3),
      corniceH: 2,
      plinth: _tone(col, -0.24),
      plinthH: 2,
      panels: {
        _BoxSide.right: [
          _Panel(
            u: bw * 0.28,
            z: 47,
            w: bw * 0.44,
            h: 2.2,
            color: const Color(0xFFE3D4B4),
            bias: 0.08,
          ),
        ],
      },
      depthBias: 0.06,
    );
  }
  // Two fishing rods leaning up at the back.
  final rodCol = _tone(body, -0.25);
  for (final fx in [0.16, 0.86]) {
    final rx = rect.left + rect.width * fx;
    _addPolyline3D(
      items,
      f,
      [
        (rx, rect.top + 5, 38),
        (rx + 3.5, rect.top + 5, 64),
        (rx + 6, rect.top + 5, 88),
      ],
      color: rodCol,
      widthWorld: 1.5,
      bias: 0.24,
      sortDepth: f.cam.depthOf(rx, rect.top + 5),
    );
  }
  return 88;
}

double _addInteriorRadio(List<_Item> items, _Frame f, Rect rect, Color body) {
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  // Side table.
  final tableW = math.min(rect.width * 0.88, 80.0);
  final tableD = math.min(rect.height * 0.62, 46.0);
  final table = Rect.fromCenter(
    center: Offset(cx, cy + rect.height * 0.1),
    width: tableW,
    height: tableD,
  );
  final drawer = _cabinetDoorPanels(
    tableW,
    body: wood,
    z0: 5,
    z1: 25,
    bays: 1,
    handleColor: light,
  );
  _addRectBlock(
    items,
    f,
    table,
    0,
    30,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    panels: {_BoxSide.right: drawer, _BoxSide.left: drawer},
  );
  final slab = Rect.fromLTRB(
    table.left - 2,
    table.top - 2,
    table.right + 2,
    table.bottom + 2,
  );
  _addRectBlock(
    items,
    f,
    slab,
    30,
    34,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 2,
    depthBias: 0.04,
  );
  // Radio body with speaker grille, dial and knobs.
  final rw = math.min(tableW * 0.74, 56.0);
  final rd = math.max(math.min(tableD * 0.52, 18.0), 10.0);
  final radio = Rect.fromCenter(
    center: Offset(cx, cy - rect.height * 0.04),
    width: rw,
    height: rd,
  );
  final shell = _mix(body, const Color(0xFF6B4A32), 0.45);
  final shellDark = _tone(shell, -0.3);
  final shellLight = _tone(shell, 0.2);
  final grilleW = rw * 0.52;
  final rp = <_Panel>[
    _Panel(
      u: 4,
      z: 37,
      w: grilleW,
      h: 16,
      color: const Color(0xFF232A31),
      bias: 0.08,
    ),
    for (var i = 0; i < 4; i++)
      _Panel(
        u: 6,
        z: 39.5 + i * 3.4,
        w: grilleW - 4,
        h: 1.3,
        color: const Color(0xFF55616E),
        bias: 0.1,
      ),
    _Panel(
      u: grilleW + 10,
      z: 45,
      w: rw * 0.3,
      h: 5,
      color: const Color(0xFFE8D8BE),
      bias: 0.08,
    ),
    _Panel(
      u: grilleW + 16,
      z: 46.8,
      w: 1.4,
      h: 2.4,
      color: shellDark,
      bias: 0.1,
    ),
    _Panel(
      u: grilleW + 10,
      z: 38.5,
      w: rw * 0.1,
      h: 4,
      color: shellDark,
      bias: 0.09,
    ),
    _Panel(
      u: grilleW + rw * 0.23,
      z: 38.5,
      w: rw * 0.1,
      h: 4,
      color: shellDark,
      bias: 0.09,
    ),
  ];
  _addRectBlock(
    items,
    f,
    radio,
    34,
    56,
    shell,
    topColor: shellLight,
    cornice: shellLight,
    corniceH: 2,
    plinth: shellDark,
    plinthH: 2,
    panels: {_BoxSide.right: rp, _BoxSide.left: rp},
    depthBias: 0.04,
  );
  // Antenna at the back corner.
  _addCylinder(
    items,
    f,
    cx: radio.left + 5,
    cy: radio.top + rd * 0.3,
    radius: 0.9,
    z0: 56,
    z1: 74,
    color: const Color(0xFFB9C2CA),
    topColor: const Color(0xFFDDE4EA),
    segments: 6,
  );
  return 74;
}

double _addInteriorTipJar(List<_Item> items, _Frame f, Rect rect, Color body) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  final r = (math.min(rect.width, rect.height) * 0.3).clamp(9.0, 14.0);
  // Little round pedestal table.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: r * 0.8,
    z0: 0,
    z1: 3,
    color: wood,
    topColor: light,
    segments: 16,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 3.2,
    z0: 3,
    z1: 26,
    color: dark,
    topColor: wood,
    segments: 10,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: r,
    z0: 26,
    z1: 30,
    color: wood,
    topColor: light,
    segments: 18,
  );
  // Glass jar with coins.
  final jarR = r * 0.62;
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: jarR,
    z0: 30,
    z1: 49,
    color: const Color(0x889CC7DE),
    topColor: const Color(0xCCD2EAF7),
    segments: 16,
    drawTop: false,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: jarR * 0.82,
    z0: 30,
    z1: 35,
    color: const Color(0xFFD9B24A),
    topColor: const Color(0xFFFFE08A),
    segments: 14,
  );
  for (var i = 0; i < 4; i++) {
    final a = i * 1.7 + 0.5;
    _addGroundDisc(
      items,
      f,
      cx: cx + math.cos(a) * jarR * 0.4,
      cy: cy + math.sin(a) * jarR * 0.4,
      radius: 2.4,
      z: 35.4 + i * 0.5,
      color: i.isEven ? const Color(0xFFFFD966) : const Color(0xFFE8B64A),
      segments: 10,
      bias: 0.16,
    );
  }
  // Lid rim.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: jarR * 1.04,
    z0: 49,
    z1: 51,
    color: const Color(0xFF8FB8CE),
    topColor: const Color(0xFFD2EAF7),
    segments: 16,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(cx, cy), width: jarR * 1.2, height: 2.2),
    51,
    52,
    const Color(0xFF3A2A1E),
    topColor: const Color(0xFF5A4636),
    depthBias: 0.1,
  );
  return 52;
}

double _addInteriorLooseWrench(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final steel = _mix(body, const Color(0xFF9DA7AF), 0.5);
  final dark = _tone(steel, -0.3);
  final light = _tone(steel, 0.26);
  final cy = rect.center.dy;
  final headR = math.min(rect.height * 0.34, 9.0);
  final headX = rect.left + headR + 2;
  // Handle bar.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(headX + headR * 0.6, cy - 2.2, rect.right - 3, cy + 2.2),
    0,
    3.2,
    steel,
    topColor: light,
    cornice: light,
    corniceH: 1.0,
    plinth: dark,
    plinthH: 1.0,
  );
  // Open-ended head.
  _addGroundDisc(
    items,
    f,
    cx: headX,
    cy: cy,
    radius: headR,
    z: 3.4,
    color: steel,
    segments: 16,
    bias: 0.14,
  );
  _addGroundDisc(
    items,
    f,
    cx: headX - headR * 0.42,
    cy: cy,
    radius: headR * 0.46,
    z: 3.6,
    color: const Color(0xFF4A4F55),
    segments: 12,
    bias: 0.18,
  );
  // Grip grooves near the other end.
  for (var i = 0; i < 3; i++) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        rect.right - 16 + i * 4,
        cy - 2.4,
        rect.right - 14 + i * 4,
        cy + 2.4,
      ),
      0,
      3.5,
      dark,
      topColor: steel,
      depthBias: 0.05,
    );
  }
  return 5;
}

double _addInteriorCardStand(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final cx = rect.center.dx;
  final wood = _propWood(body);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  final footR = (math.min(rect.width, rect.height) * 0.26).clamp(8.0, 14.0);
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: rect.center.dy,
    radius: footR,
    z0: 0,
    z1: 3,
    color: wood,
    topColor: light,
    segments: 14,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: rect.center.dy,
    radius: 2.6,
    z0: 3,
    z1: 27,
    color: dark,
    topColor: wood,
    segments: 10,
  );
  final cardW = math.max(rect.width * 0.72, 26.0);
  final cardH = math.max(rect.height * 0.44, 18.0);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(cx, rect.center.dy),
      width: cardW,
      height: 3.2,
    ),
    27,
    29,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 1.5,
    depthBias: 0.04,
  );
  final cardTop = 29 + cardH;
  final header = _mix(body, const Color(0xFF3F7CAC), 0.45);
  final cardPanels = <_Panel>[
    _Panel(
      u: 3,
      z: 32,
      w: cardW - 6,
      h: cardH - 6,
      color: const Color(0xFFF7F1E3),
      bias: 0.06,
    ),
    _Panel(
      u: 5,
      z: cardTop - 11,
      w: cardW - 10,
      h: 6,
      color: header,
      bias: 0.08,
    ),
    _Panel(
      u: 5,
      z: cardTop - 15.5,
      w: cardW * 0.55,
      h: 2.2,
      color: _tone(header, -0.34),
      bias: 0.08,
    ),
    for (var i = 0; i < 3; i++)
      _Panel(
        u: 5,
        z: 36 + i * 4.2,
        w: (cardW - 10) * (0.78 - i * 0.14),
        h: 1.8,
        color: const Color(0xFF8A8274),
        bias: 0.08,
      ),
    _Panel(
      u: cardW - 14,
      z: 35,
      w: 8,
      h: 8,
      color: const Color(0xFFE8A33D),
      bias: 0.09,
    ),
  ];
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(cx, rect.center.dy),
      width: cardW,
      height: 2.6,
    ),
    29,
    cardTop,
    const Color(0xFFE8DFCB),
    topColor: Colors.white,
    cornice: const Color(0xFFC9BFA8),
    corniceH: 2,
    plinth: const Color(0xFFB3A88F),
    plinthH: 2,
    panels: {_BoxSide.right: cardPanels, _BoxSide.left: cardPanels},
    depthBias: 0.06,
  );
  return cardTop + 2;
}

double _addInteriorLooseBook(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final cover = _mix(body, const Color(0xFF3F6FA3), 0.45);
  final coverDark = _tone(cover, -0.28);
  final coverLight = _tone(cover, 0.18);
  // Bottom cover.
  _addRectBlock(
    items,
    f,
    rect,
    0,
    1.6,
    coverDark,
    topColor: cover,
    plinth: _tone(cover, -0.4),
    plinthH: 0.8,
  );
  // Page block.
  _addRectBlock(
    items,
    f,
    _insetRect(rect, 3, 2.5),
    1.6,
    4.4,
    const Color(0xFFF2E9D6),
    topColor: const Color(0xFFFBF5E7),
    cornice: const Color(0xFFD9CFB8),
    corniceH: 1.0,
  );
  // Top cover, slightly lifted look.
  _addRectBlock(
    items,
    f,
    _insetRect(rect, 1.5, 1.5),
    4.4,
    6.0,
    cover,
    topColor: coverLight,
    cornice: coverLight,
    corniceH: 1.0,
    plinth: coverDark,
    plinthH: 1.0,
    depthBias: 0.06,
  );
  // Title stripe on the cover.
  _addRectBlock(
    items,
    f,
    Rect.fromLTWH(
      rect.left + rect.width * 0.22,
      rect.top + rect.height * 0.34,
      rect.width * 0.4,
      rect.height * 0.32,
    ),
    6.0,
    6.6,
    const Color(0xFFF2D06B),
    topColor: const Color(0xFFFFE69A),
    cornice: const Color(0xFFD9B24A),
    corniceH: 0.5,
    depthBias: 0.1,
  );
  // Bookmark ribbon sticking out of the pages.
  _addRectBlock(
    items,
    f,
    Rect.fromLTWH(rect.right - 10, rect.top + 2, 3.2, rect.height * 0.42),
    1.6,
    6.9,
    const Color(0xFFC7443E),
    topColor: const Color(0xFFE25B54),
    depthBias: 0.14,
  );
  return 7;
}

double _addInteriorGeneric(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  InteriorProp prop,
) {
  final height = _propHeight(prop);
  final dark = _tone(body, -0.28);
  final light = _tone(body, 0.2);
  final short = height < 46;
  final faceLen = rect.width;
  final panels = short
      ? <_Panel>[
          _Panel(
            u: 3,
            z: height * 0.28,
            w: faceLen - 6,
            h: height * 0.44,
            color: _tone(body, 0.08),
            bias: 0.06,
          ),
          _Panel(
            u: 6,
            z: height * 0.36,
            w: faceLen - 12,
            h: height * 0.28,
            color: _tone(body, -0.08),
            bias: 0.08,
          ),
        ]
      : _cabinetDoorPanels(
          faceLen,
          body: body,
          z0: 6,
          z1: height - 10,
          bays: faceLen > 120 ? 2 : 1,
          handleColor: light,
        );
  _addRectBlock(
    items,
    f,
    rect,
    0,
    height,
    body,
    topColor: light,
    cornice: light,
    corniceH: math.min(6.0, height * 0.14),
    plinth: dark,
    plinthH: math.min(7.0, height * 0.16),
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return height;
}

// ---------------------------------------------------------------------------
// Storage, shelves, appliances and heavy fixtures
// ---------------------------------------------------------------------------

double _addInteriorStorage(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  if (label.contains('VENDING')) {
    return _addInteriorVending(items, f, rect, body, prop);
  }
  if (label.contains('FRIDGE') || label.contains('FREEZER')) {
    return _addInteriorFridge(items, f, rect, body);
  }
  if (label.contains('STOVE')) {
    return _addInteriorStove(items, f, rect, body);
  }
  if (label.contains('LOCKERS')) {
    return _addInteriorLockers(items, f, rect, body);
  }
  if (label.contains('ELEVATOR')) {
    return _addInteriorElevator(items, f, rect, body);
  }
  if (label.contains('VAULT')) {
    return _addInteriorVault(items, f, rect, body);
  }
  if (label.contains('CELLS')) {
    return _addInteriorCells(items, f, rect, body);
  }
  if (label.contains('SHELV') ||
      label.contains('BOOKCASE') ||
      label.contains('LIBRARY') ||
      label.contains('MANGA') ||
      label.contains('STATIONERY') ||
      label.contains('STUDY') ||
      label.contains('MAGAZINES') ||
      label.contains('SPARES') ||
      label.contains('CABINET') ||
      label.contains('GADGETS')) {
    return _addInteriorShelving(items, f, rect, body, label, prop);
  }
  // CLOSET / WARDROBE.
  return _addInteriorWardrobe(items, f, rect, body);
}

double _addInteriorWardrobe(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final wood = _mix(body, const Color(0xFF7A5A3A), 0.24);
  final dark = _tone(wood, -0.28);
  final light = _tone(wood, 0.18);
  const h = 96.0;
  final panels = _cabinetDoorPanels(
    rect.width,
    body: wood,
    z0: 8,
    z1: h - 12,
    bays: 2,
    handleColor: const Color(0xFFD9C7A6),
  );
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 5,
    plinth: dark,
    plinthH: 7,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorFridge(List<_Item> items, _Frame f, Rect rect, Color body) {
  final metal = _mix(body, const Color(0xFFD5DCE0), 0.48);
  final dark = _tone(metal, -0.28);
  final light = _tone(metal, 0.2);
  const h = 100.0;
  final faceLen = rect.width;
  final handleX = math.max(5.0, faceLen - 14);
  final panels = <_Panel>[
    // Freezer door.
    _Panel(
      u: 4,
      z: 68,
      w: faceLen - 8,
      h: 24,
      color: _tone(metal, 0.06),
      bias: 0.06,
    ),
    _Panel(
      u: 7,
      z: 71,
      w: faceLen - 14,
      h: 18,
      color: _tone(metal, 0.12),
      bias: 0.08,
    ),
    // Fridge door.
    _Panel(
      u: 4,
      z: 8,
      w: faceLen - 8,
      h: 56,
      color: _tone(metal, 0.06),
      bias: 0.06,
    ),
    _Panel(
      u: 7,
      z: 11,
      w: faceLen - 14,
      h: 50,
      color: _tone(metal, 0.12),
      bias: 0.08,
    ),
    // Door handles.
    _Panel(
      u: handleX,
      z: 74,
      w: 3,
      h: 13,
      color: const Color(0xFFEDF1F3),
      bias: 0.1,
    ),
    _Panel(
      u: handleX,
      z: 40,
      w: 3,
      h: 18,
      color: const Color(0xFFEDF1F3),
      bias: 0.1,
    ),
    // Vent grille near the bottom.
    _Panel(u: 8, z: 1.5, w: faceLen - 16, h: 3.5, color: dark, bias: 0.09),
  ];
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorShelving(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final wood = _mix(body, const Color(0xFF7A5A3A), 0.3);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  const h = 88.0;
  final faceLen = rect.width;
  final bays = math.max(2, (faceLen / 42).round());
  final rnd = math.Random(_propSeed(prop));
  final isShelf = label.contains('SHELV');
  final panels = <_Panel>[
    // Dark backing recess.
    _Panel(
      u: 2,
      z: 4,
      w: faceLen - 4,
      h: h - 10,
      color: _tone(wood, -0.4),
      bias: 0.04,
    ),
  ];
  for (var level = 0; level < 4; level++) {
    final zBase = 8.0 + level * 19.5;
    panels.add(
      _Panel(
        u: 2,
        z: zBase + 15,
        w: faceLen - 4,
        h: 4,
        color: light,
        bias: 0.07,
      ),
    );
    const gap = 3.0;
    final bayW = (faceLen - 4 - gap * (bays + 1)) / bays;
    for (var b = 0; b < bays; b++) {
      final bu = 2 + gap + b * (bayW + gap);
      if (isShelf && (b + level) % 3 == 2) {
        final col = _shelfItemColor(rnd);
        panels.add(
          _Panel(
            u: bu + bayW * 0.1,
            z: zBase + 3,
            w: bayW * 0.8,
            h: 11.5,
            color: col,
            bias: 0.1,
          ),
        );
      } else {
        var u = bu + 1;
        final end = bu + bayW - 1;
        while (u < end - 2) {
          final bw = 2.2 + rnd.nextDouble() * 3.4;
          final bh = 8.0 + rnd.nextDouble() * 6.5;
          final col = _shelfItemColor(rnd);
          panels.add(
            _Panel(
              u: u,
              z: zBase + 2,
              w: math.min(bw, end - u),
              h: bh,
              color: col,
              bias: 0.09,
            ),
          );
          u += bw + 0.9;
        }
      }
    }
  }
  // Vertical dividers.
  const gap2 = 3.0;
  final bw2 = (faceLen - 4 - gap2 * (bays + 1)) / bays;
  for (var b = 0; b < bays; b++) {
    final u = 2 + gap2 + b * (bw2 + gap2) + bw2 + gap2 * 0.35;
    panels.add(_Panel(u: u, z: 6, w: 2.2, h: h - 18, color: light, bias: 0.08));
  }
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorLockers(List<_Item> items, _Frame f, Rect rect, Color body) {
  final metal = _mix(body, const Color(0xFF7FA8A0), 0.35);
  final dark = _tone(metal, -0.32);
  final light = _tone(metal, 0.2);
  const h = 92.0;
  final faceLen = rect.width;
  final bays = math.max(2, (faceLen / 30).round());
  const gap = 2.5;
  final bayW = (faceLen - gap * (bays + 1)) / bays;
  final panels = <_Panel>[];
  for (var i = 0; i < bays; i++) {
    final u = gap + i * (bayW + gap);
    panels.add(
      _Panel(
        u: u,
        z: 5,
        w: bayW,
        h: h - 14,
        color: _tone(metal, 0.04),
        bias: 0.06,
      ),
    );
    panels.add(
      _Panel(
        u: u + bayW * 0.14,
        z: 9,
        w: bayW * 0.72,
        h: h - 24,
        color: _tone(metal, 0.1),
        bias: 0.08,
      ),
    );
    // Vent slits near the top.
    for (var v = 0; v < 3; v++) {
      panels.add(
        _Panel(
          u: u + bayW * 0.24,
          z: h - 22 + v * 3.2,
          w: bayW * 0.52,
          h: 1.5,
          color: dark,
          bias: 0.1,
        ),
      );
    }
    // Latch and handle.
    panels.add(
      _Panel(u: u + bayW * 0.72, z: 38, w: 3, h: 10, color: light, bias: 0.11),
    );
  }
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorStove(List<_Item> items, _Frame f, Rect rect, Color body) {
  final metal = _mix(body, const Color(0xFFC9CED2), 0.4);
  final dark = _tone(metal, -0.34);
  final light = _tone(metal, 0.2);
  const h = 58.0;
  final faceLen = rect.width;
  final panels = <_Panel>[
    // Oven door glass.
    _Panel(
      u: 5,
      z: 8,
      w: faceLen - 10,
      h: 34,
      color: _tone(metal, 0.05),
      bias: 0.06,
    ),
    _Panel(
      u: 10,
      z: 13,
      w: faceLen - 20,
      h: 24,
      color: const Color(0xFF1C252E),
      bias: 0.08,
    ),
    _Panel(
      u: 8,
      z: 16,
      w: faceLen - 16,
      h: 4,
      color: Colors.white.withValues(alpha: 0.14),
      bias: 0.1,
    ),
    // Handle.
    _Panel(
      u: 8,
      z: 44,
      w: faceLen - 16,
      h: 3,
      color: const Color(0xFFDCE2E6),
      bias: 0.1,
    ),
    // Knob row.
    _Panel(u: faceLen * 0.25, z: 51, w: 5, h: 4, color: dark, bias: 0.09),
    _Panel(u: faceLen * 0.5, z: 51, w: 5, h: 4, color: dark, bias: 0.09),
    _Panel(u: faceLen * 0.75, z: 51, w: 5, h: 4, color: dark, bias: 0.09),
  ];
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  // Cooktop with burners.
  final cook = Rect.fromLTRB(
    rect.left - 1,
    rect.top - 1,
    rect.right + 1,
    rect.bottom + 1,
  );
  _addRectBlock(
    items,
    f,
    cook,
    h,
    h + 1.6,
    const Color(0xFF20252B),
    topColor: const Color(0xFF2E353D),
    cornice: const Color(0xFF4B535C),
    corniceH: 1.2,
    depthBias: 0.06,
  );
  for (var i = 0; i < 4; i++) {
    final bx = rect.left + rect.width * (i.isEven ? 0.28 : 0.72);
    final by = rect.top + rect.height * (i < 2 ? 0.28 : 0.72);
    _addGroundDisc(
      items,
      f,
      cx: bx,
      cy: by,
      radius: math.min(rect.width, rect.height) * 0.13,
      z: h + 2.0,
      color: const Color(0xFF3D444C),
      bias: 0.1,
    );
  }
  return h + 2;
}

double _addInteriorVending(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  InteriorProp prop,
) {
  final dark = _tone(body, -0.36);
  final light = _tone(body, 0.2);
  const h = 96.0;
  final rnd = math.Random(_propSeed(prop));
  final faceLen = rect.width;
  final panels = <_Panel>[];
  // Lit sign band across the top.
  panels.add(
    _Panel(
      u: 4,
      z: h - 14,
      w: faceLen - 8,
      h: 10,
      color: _mix(body, Colors.white, 0.42),
      bias: 0.1,
    ),
  );
  // Glass display window.
  final gw = faceLen * 0.58;
  final gu = faceLen * 0.08;
  panels.add(
    _Panel(u: gu - 2, z: 26, w: gw + 4, h: 54, color: dark, bias: 0.07),
  );
  panels.add(
    _Panel(
      u: gu,
      z: 28,
      w: gw,
      h: 50,
      color: const Color(0xFF1E2B36),
      bias: 0.085,
    ),
  );
  for (var row = 0; row < 4; row++) {
    final zBase = 31.0 + row * 11.5;
    panels.add(
      _Panel(
        u: gu + 1.5,
        z: zBase + 8,
        w: gw - 3,
        h: 1.6,
        color: const Color(0xFF8A96A0),
        bias: 0.1,
      ),
    );
    for (var col = 0; col < 4; col++) {
      final cw = (gw - 5) / 4;
      final colC = _vendingProductColor(rnd, row, col);
      panels.add(
        _Panel(
          u: gu + 2.5 + col * cw,
          z: zBase + 1.5 + rnd.nextDouble() * 1.5,
          w: cw * 0.62,
          h: 6.5,
          color: colC,
          bias: 0.11,
        ),
      );
    }
  }
  // Glass highlight.
  panels.add(
    _Panel(
      u: gu + 3,
      z: 34,
      w: 3,
      h: 38,
      color: Colors.white.withValues(alpha: 0.18),
      bias: 0.13,
    ),
  );
  // Side control column.
  final cu = gu + gw + 6;
  final cw2 = faceLen - cu - 5;
  if (cw2 > 6) {
    panels.add(
      _Panel(u: cu, z: 62, w: cw2, h: 14, color: _tone(dark, 0.12), bias: 0.09),
    );
    panels.add(
      _Panel(
        u: cu + cw2 * 0.2,
        z: 65,
        w: cw2 * 0.6,
        h: 6,
        color: const Color(0xFF7FE6A8),
        bias: 0.11,
      ),
    );
    panels.add(
      _Panel(u: cu, z: 42, w: cw2, h: 16, color: _tone(body, -0.2), bias: 0.09),
    );
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 2; c++) {
        panels.add(
          _Panel(
            u: cu + 2 + c * cw2 * 0.45,
            z: 44 + r * 4,
            w: cw2 * 0.32,
            h: 2.6,
            color: const Color(0xFFD8DDE2),
            bias: 0.11,
          ),
        );
      }
    }
  }
  // Dispenser slot at the bottom.
  panels.add(
    _Panel(
      u: gu,
      z: 8,
      w: gw,
      h: 12,
      color: const Color(0xFF14181D),
      bias: 0.09,
    ),
  );
  panels.add(
    _Panel(
      u: gu + 3,
      z: 11,
      w: gw - 6,
      h: 2,
      color: _mix(body, Colors.white, 0.28),
      bias: 0.11,
    ),
  );
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    body,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorElevator(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final frame = _mix(body, const Color(0xFF4C4A45), 0.45);
  final metal = _mix(body, const Color(0xFFC9CED2), 0.32);
  final dark = _tone(metal, -0.32);
  final light = _tone(metal, 0.22);
  const h = 108.0;
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    frame,
    topColor: _tone(frame, 0.16),
    cornice: _tone(frame, 0.26),
    corniceH: 5,
    plinth: _tone(frame, -0.3),
    plinthH: 6,
  );
  // Sliding metal doors proud of the south face.
  final doorRect = Rect.fromLTRB(
    rect.left + 9,
    rect.bottom - 1,
    rect.right - 9,
    rect.bottom + 2.5,
  );
  final faceLen = doorRect.width;
  final seam = <_Panel>[
    _Panel(
      u: 4,
      z: 6,
      w: faceLen / 2 - 6,
      h: h - 24,
      color: _tone(metal, 0.08),
      bias: 0.07,
    ),
    _Panel(
      u: faceLen / 2 + 2,
      z: 6,
      w: faceLen / 2 - 6,
      h: h - 24,
      color: _tone(metal, 0.08),
      bias: 0.07,
    ),
    _Panel(
      u: faceLen / 2 - 1.2,
      z: 6,
      w: 2.4,
      h: h - 24,
      color: dark,
      bias: 0.09,
    ),
    // Floor indicator above the doors.
    _Panel(
      u: faceLen * 0.32,
      z: h - 12,
      w: faceLen * 0.36,
      h: 6,
      color: const Color(0xFF1B2229),
      bias: 0.1,
    ),
    _Panel(
      u: faceLen * 0.4,
      z: h - 10.5,
      w: faceLen * 0.2,
      h: 3,
      color: const Color(0xFFFFC857),
      bias: 0.12,
    ),
  ];
  _addRectBlock(
    items,
    f,
    doorRect,
    4,
    h - 12,
    metal,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 4,
    panels: {_BoxSide.right: seam, _BoxSide.left: seam},
    depthBias: 0.04,
  );
  // Call button panel beside the doors.
  final btn = Rect.fromLTRB(
    rect.right - 8,
    rect.bottom,
    rect.right - 1,
    rect.bottom + 2.5,
  );
  _addRectBlock(
    items,
    f,
    btn,
    46,
    58,
    _tone(frame, 0.15),
    topColor: _tone(frame, 0.3),
    cornice: _tone(frame, 0.28),
    corniceH: 2,
    depthBias: 0.08,
  );
  _addDisc3D(
    items,
    f,
    center: (btn.center.dx, btn.bottom + 0.5, 52),
    ux: 1,
    uy: 0,
    radius: 2.6,
    color: const Color(0xFFFFD966),
    bias: 0.2,
  );
  return h;
}

double _addInteriorVault(List<_Item> items, _Frame f, Rect rect, Color body) {
  final steel = _mix(body, const Color(0xFF6B7178), 0.45);
  final dark = _tone(steel, -0.32);
  final light = _tone(steel, 0.22);
  const h = 104.0;
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    steel,
    topColor: light,
    cornice: light,
    corniceH: 5,
    plinth: dark,
    plinthH: 6,
  );
  final doorRect = Rect.fromLTRB(
    rect.left + 8,
    rect.bottom - 1,
    rect.right - 8,
    rect.bottom + 2.5,
  );
  _addRectBlock(
    items,
    f,
    doorRect,
    8,
    h - 12,
    _tone(steel, 0.08),
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 4,
    depthBias: 0.05,
  );
  final cx = doorRect.center.dx;
  final faceY = doorRect.bottom + 0.7;
  final wheelR = math.min(doorRect.width * 0.32, 26.0);
  final wheelC = (cx, faceY, 54.0);
  // Heavy wheel with hub and spokes.
  _addDisc3D(
    items,
    f,
    center: wheelC,
    ux: 1,
    uy: 0,
    radius: wheelR,
    color: _tone(steel, 0.24),
    strokeColor: dark,
    strokeWidth: 3.0,
    bias: 0.25,
    segments: 20,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, faceY + 0.2, 54.0),
    ux: 1,
    uy: 0,
    radius: wheelR * 0.34,
    color: dark,
    strokeColor: light,
    strokeWidth: 1.8,
    bias: 0.28,
    segments: 14,
  );
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 4;
    final dx = math.cos(a) * wheelR * 0.86;
    final dz = math.sin(a) * wheelR * 0.86;
    _addPolyline3D(
      items,
      f,
      [(cx - dx, faceY + 0.3, 54.0 - dz), (cx + dx, faceY + 0.3, 54.0 + dz)],
      color: _tone(steel, 0.3),
      widthWorld: 2.6,
      bias: 0.3,
      sortDepth: f.cam.depthOf(cx, doorRect.bottom),
    );
  }
  // Hinges down the left edge of the door.
  for (final z in [16.0, 54.0, 90.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        doorRect.left - 3,
        doorRect.bottom,
        doorRect.left + 3,
        doorRect.bottom + 2.5,
      ),
      z,
      z + 7,
      dark,
      topColor: light,
      depthBias: 0.12,
    );
  }
  return h;
}

double _addInteriorCells(List<_Item> items, _Frame f, Rect rect, Color body) {
  final steel = _mix(body, const Color(0xFF737980), 0.45);
  final dark = _tone(steel, -0.38);
  final light = _tone(steel, 0.24);
  const h = 92.0;
  final faceLen = rect.width;
  final panels = <_Panel>[
    _Panel(
      u: 2,
      z: 2,
      w: faceLen - 4,
      h: h - 6,
      color: const Color(0xFF222831),
      bias: 0.03,
    ),
  ];
  final n = math.max(4, (faceLen / 22).round());
  for (var i = 0; i < n; i++) {
    final u = 4 + i * (faceLen - 8) / (n - 1) - 2;
    panels.add(_Panel(u: u, z: 2, w: 4, h: h - 6, color: light, bias: 0.08));
  }
  for (final z in [24.0, 64.0]) {
    panels.add(_Panel(u: 0, z: z, w: faceLen, h: 5, color: steel, bias: 0.09));
  }
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    dark,
    topColor: steel,
    cornice: light,
    corniceH: 4,
    plinth: _tone(steel, -0.22),
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorTires(List<_Item> items, _Frame f, Rect rect, Color body) {
  final rubber = _tone(body, -0.12);
  final tread = const Color(0xFF383838);
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final r = math.min(rect.width, rect.height) * 0.36;
  // Rack uprights.
  for (final px in [rect.left + 2, rect.right - 8]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTWH(px, rect.top + 6, 6, 9),
      0,
      78,
      const Color(0xFF5A6470),
      topColor: const Color(0xFF7A8794),
      plinth: const Color(0xFF333B44),
      plinthH: 4,
    );
  }
  for (var i = 0; i < 5; i++) {
    final z0 = 4.0 + i * 13.0;
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: r,
      z0: z0,
      z1: z0 + 10,
      color: rubber,
      topColor: tread,
      segments: 18,
      bias: 0.05 + i * 0.008,
    );
    _addGroundDisc(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: r * 0.46,
      z: z0 + 10.4,
      color: const Color(0xFF1A1A1A),
      segments: 16,
      bias: 0.1 + i * 0.008,
    );
  }
  return 71;
}

// ---------------------------------------------------------------------------
// Notice boards, church pieces, ATM, water features
// ---------------------------------------------------------------------------

double _addInteriorBoard(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final isChalk = label.contains('BLACKBOARD') || label.contains('CHALKBOARD');
  final isBell = label.contains('BELL');
  final frame = _mix(const Color(0xFF6B4A32), body, 0.18);
  final frameDark = _tone(frame, -0.28);
  final frameLight = _tone(frame, 0.18);
  const h = 80.0;
  final boardW = math.max(rect.width * 0.86, 34.0);
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final thick = (rect.height * 0.25).clamp(5.0, 10.0).toDouble();
  // A-frame feet.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(cx, cy),
      width: boardW + 10,
      height: math.max(rect.height * 0.6, 22.0),
    ),
    0,
    7,
    frame,
    topColor: frameLight,
    cornice: frameLight,
    corniceH: 2,
    plinth: frameDark,
    plinthH: 3,
  );
  // Support posts behind the board.
  for (final sx in [cx - boardW * 0.4, cx + boardW * 0.4]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(sx, cy + 3), width: 6, height: 6),
      0,
      h + 2,
      frame,
      topColor: frameLight,
      plinth: frameDark,
      plinthH: 4,
      depthBias: 0.01,
    );
  }
  final boardZ0 = 18.0;
  final boardZ1 = h - 4;
  final board = Rect.fromLTRB(
    cx - boardW / 2,
    cy - thick / 2,
    cx + boardW / 2,
    cy + thick / 2,
  );
  final faceLen = board.width;
  const pad = 6.0;
  final fieldH = (boardZ1 - boardZ0) - pad * 2;
  final fieldW = faceLen - pad * 2;
  final fieldCol = isChalk
      ? const Color(0xFF22382E)
      : _mix(body, const Color(0xFFE8D8BE), 0.35);
  final rnd = math.Random(_propSeed(prop));
  final panels = <_Panel>[
    _Panel(
      u: pad,
      z: boardZ0 + pad,
      w: fieldW,
      h: fieldH,
      color: fieldCol,
      bias: 0.06,
    ),
  ];
  if (isChalk) {
    for (var i = 0; i < 5; i++) {
      final z = boardZ0 + pad + 6 + i * 8.5;
      final w = fieldW * (0.32 + rnd.nextDouble() * 0.46);
      final x = pad + 4 + rnd.nextDouble() * 6;
      panels.add(
        _Panel(
          u: x,
          z: z,
          w: math.min(w, faceLen - pad - 4 - x),
          h: 1.8,
          color: Colors.white.withValues(alpha: 0.72),
          bias: 0.09,
        ),
      );
    }
  } else {
    const cols = [
      Color(0xFFF6EEDC),
      Color(0xFFFFF7C9),
      Color(0xFFE8F0FA),
      Color(0xFFFBE2D8),
    ];
    final sheetW = math.min(fieldW / 3.4, 32.0);
    final sheetH = fieldH * 0.42;
    for (var i = 0; i < 3; i++) {
      final x = pad + 5 + i * ((fieldW - sheetW - 6) / 2.2);
      final z = boardZ0 + pad + 6 + (i.isEven ? 0 : sheetH * 0.35);
      final col = cols[(i + _propSeed(prop)) % cols.length];
      panels.add(
        _Panel(u: x, z: z, w: sheetW, h: sheetH, color: col, bias: 0.085),
      );
      panels.add(
        _Panel(
          u: x + 3,
          z: z + sheetH - 6,
          w: sheetW - 6,
          h: 1.8,
          color: _tone(col, -0.35),
          bias: 0.1,
        ),
      );
      panels.add(
        _Panel(
          u: x + 3,
          z: z + sheetH - 11,
          w: (sheetW - 6) * 0.6,
          h: 1.8,
          color: _tone(col, -0.35),
          bias: 0.1,
        ),
      );
    }
  }
  _addRectBlock(
    items,
    f,
    board,
    boardZ0,
    boardZ1,
    frame,
    topColor: frameLight,
    cornice: frameLight,
    corniceH: 3,
    plinth: frameDark,
    plinthH: 3,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
    depthBias: 0.04,
  );
  if (isChalk) {
    // Chalk ledge with a stick of chalk.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        board.left - 2,
        board.bottom - 1,
        board.right + 2,
        board.bottom + 4,
      ),
      boardZ0 - 2,
      boardZ0 + 2,
      frameLight,
      topColor: _tone(frameLight, 0.2),
      cornice: frameLight,
      corniceH: 1.5,
      plinth: frameDark,
      plinthH: 2,
      depthBias: 0.08,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        board.left + 8,
        board.bottom + 0.5,
        board.left + 20,
        board.bottom + 3.5,
      ),
      boardZ0 + 2,
      boardZ0 + 4,
      Colors.white,
      topColor: Colors.white,
      depthBias: 0.12,
    );
  }
  if (isBell) {
    // Three brass bells mounted on the face.
    final bellCol = _mix(body, const Color(0xFFFFCF6B), 0.55);
    for (var i = 0; i < 3; i++) {
      _addSphere(
        items,
        f,
        cx + (i - 1) * boardW * 0.24,
        board.bottom + 0.8,
        42.0 + (i == 1 ? 10 : 0),
        6.5 + (i == 1 ? 1.5 : 0),
        bellCol,
        rim: _tone(bellCol, -0.35),
        highlight: 0.9,
        bias: 0.3,
      );
    }
  }
  return h + 2;
}

double _addInteriorAltar(List<_Item> items, _Frame f, Rect rect, Color body) {
  final cloth = body;
  final clothShade = _tone(cloth, -0.16);
  final gold = const Color(0xFFD9B24A);
  final wood = const Color(0xFF6B4A32);
  final woodDark = _tone(wood, -0.3);
  // Stone/wood footing under the cloth.
  _addRectBlock(
    items,
    f,
    _insetRect(rect, 6, 5),
    0,
    8,
    wood,
    topColor: _tone(wood, 0.16),
    plinth: woodDark,
    plinthH: 3,
  );
  final faceLen = rect.width;
  final frontPanels = <_Panel>[
    _Panel(
      u: faceLen * 0.5 - 2.2,
      z: 15,
      w: 4.4,
      h: 15,
      color: gold,
      bias: 0.07,
    ),
    _Panel(u: faceLen * 0.5 - 8, z: 21, w: 16, h: 4.4, color: gold, bias: 0.07),
    _Panel(u: 4, z: 10, w: faceLen - 8, h: 2.4, color: gold, bias: 0.07),
  ];
  _addRectBlock(
    items,
    f,
    rect,
    8,
    34,
    cloth,
    topColor: _tone(cloth, 0.3),
    cornice: _tone(cloth, 0.2),
    corniceH: 3,
    plinth: clothShade,
    plinthH: 5,
    panels: {_BoxSide.right: frontPanels, _BoxSide.left: frontPanels},
  );
  // Overhanging mensa top.
  final top = Rect.fromLTRB(
    rect.left - 4,
    rect.top - 3,
    rect.right + 4,
    rect.bottom + 3,
  );
  _addRectBlock(
    items,
    f,
    top,
    34,
    39,
    cloth,
    topColor: Colors.white,
    cornice: Colors.white,
    corniceH: 3,
    depthBias: 0.04,
  );
  // Brass candlesticks at both ends.
  final candle = const Color(0xFFF4EBD8);
  for (final fx in [0.14, 0.86]) {
    final cx = rect.left + rect.width * fx;
    final cy = rect.center.dy;
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: 2.6,
      z0: 39,
      z1: 54,
      color: gold,
      topColor: _tone(gold, 0.3),
      segments: 10,
    );
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: 1.8,
      z0: 54,
      z1: 62,
      color: candle,
      topColor: Colors.white,
      segments: 10,
    );
    _addSphere(
      items,
      f,
      cx,
      cy,
      64,
      2.4,
      const Color(0xFFFFD27A),
      highlight: 0.9,
      bias: 0.3,
    );
    _addGlow(items, f, cx, cy, 64, 9, const Color(0x66FFB74D), bias: 0.35);
  }
  return 66;
}

double _addInteriorCandles(List<_Item> items, _Frame f, Rect rect, Color body) {
  final stand = _propWood(body);
  final dark = _tone(stand, -0.32);
  final light = _tone(stand, 0.17);
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final standW = rect.width * 0.78;
  final standD = rect.height * 0.5;
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(cx, cy), width: standW, height: standD),
    0,
    17,
    stand,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 4,
  );
  final wax = _mix(body, const Color(0xFFF7EEDB), 0.55);
  const count = 5;
  final rnd = math.Random(
    ((rect.left * 7) + (rect.top * 13) + body.toARGB32()).toInt() & 0x7fffffff,
  );
  for (var i = 0; i < count; i++) {
    final t = count == 1 ? 0.5 : i / (count - 1);
    final x = rect.left + rect.width * (0.16 + 0.68 * t);
    final y = cy + (i.isEven ? -standD * 0.16 : standD * 0.16);
    final tall = 12.0 + rnd.nextDouble() * 14.0 + (i == 2 ? 6 : 0);
    _addCylinder(
      items,
      f,
      cx: x,
      cy: y,
      radius: 2.4,
      z0: 17,
      z1: 17 + tall,
      color: wax,
      topColor: Colors.white,
      segments: 10,
      bias: 0.04 + i * 0.01,
    );
    _addSphere(
      items,
      f,
      x,
      y,
      17 + tall + 2.4,
      2.0,
      const Color(0xFFFFD27A),
      highlight: 0.95,
      bias: 0.3,
    );
    if (i == 2) {
      _addGlow(
        items,
        f,
        x,
        y,
        17 + tall + 2.4,
        12,
        const Color(0x55FFB74D),
        bias: 0.35,
      );
    }
  }
  return 46;
}

double _addInteriorAtm(List<_Item> items, _Frame f, Rect rect, Color body) {
  final dark = _tone(body, -0.35);
  final light = _tone(body, 0.22);
  const h = 96.0;
  final faceLen = rect.width;
  final panels = <_Panel>[
    // Bank header band.
    _Panel(u: 3, z: h - 13, w: faceLen - 6, h: 9, color: light, bias: 0.09),
    _Panel(
      u: faceLen * 0.32,
      z: h - 10.5,
      w: faceLen * 0.36,
      h: 3.5,
      color: Colors.white.withValues(alpha: 0.8),
      bias: 0.11,
    ),
    // Screen surround + screen.
    _Panel(
      u: faceLen * 0.13,
      z: 54,
      w: faceLen * 0.52,
      h: 26,
      color: dark,
      bias: 0.07,
    ),
    _Panel(
      u: faceLen * 0.16,
      z: 57,
      w: faceLen * 0.46,
      h: 20,
      color: const Color(0xFF3FB6A8),
      bias: 0.09,
    ),
    _Panel(
      u: faceLen * 0.19,
      z: 61,
      w: faceLen * 0.26,
      h: 3,
      color: Colors.white.withValues(alpha: 0.55),
      bias: 0.11,
    ),
    _Panel(
      u: faceLen * 0.19,
      z: 66,
      w: faceLen * 0.34,
      h: 2.4,
      color: Colors.white.withValues(alpha: 0.4),
      bias: 0.11,
    ),
    // Keypad.
    _Panel(
      u: faceLen * 0.72,
      z: 52,
      w: faceLen * 0.18,
      h: 24,
      color: dark,
      bias: 0.07,
    ),
  ];
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 2; c++) {
      panels.add(
        _Panel(
          u: faceLen * 0.74 + c * faceLen * 0.08,
          z: 54.5 + r * 5.2,
          w: faceLen * 0.055,
          h: 3.4,
          color: const Color(0xFFD8DDE2),
          bias: 0.1,
        ),
      );
    }
  }
  // Card slot and cash dispenser.
  panels.add(
    _Panel(
      u: faceLen * 0.16,
      z: 43,
      w: faceLen * 0.42,
      h: 2.4,
      color: dark,
      bias: 0.09,
    ),
  );
  panels.add(
    _Panel(
      u: faceLen * 0.14,
      z: 15,
      w: faceLen * 0.72,
      h: 14,
      color: dark,
      bias: 0.07,
    ),
  );
  panels.add(
    _Panel(
      u: faceLen * 0.18,
      z: 18,
      w: faceLen * 0.64,
      h: 4,
      color: const Color(0xFF5D6A75),
      bias: 0.09,
    ),
  );
  _addRectBlock(
    items,
    f,
    rect,
    0,
    h,
    body,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  return h;
}

double _addInteriorWaterCooler(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final dark = _tone(body, -0.32);
  final light = _tone(body, 0.22);
  const baseH = 44.0;
  final faceLen = rect.width;
  final panels = <_Panel>[
    _Panel(
      u: 5,
      z: 6,
      w: faceLen - 10,
      h: baseH - 15,
      color: _tone(body, 0.06),
      bias: 0.06,
    ),
    _Panel(
      u: 8,
      z: 9,
      w: faceLen - 16,
      h: baseH - 21,
      color: _tone(body, 0.12),
      bias: 0.08,
    ),
    // Drip tray recess and spigots.
    _Panel(
      u: faceLen * 0.26,
      z: 31,
      w: faceLen * 0.48,
      h: 5,
      color: const Color(0xFF1E252B),
      bias: 0.09,
    ),
    _Panel(
      u: faceLen * 0.34,
      z: 36,
      w: faceLen * 0.12,
      h: 5,
      color: const Color(0xFF4E6A78),
      bias: 0.09,
    ),
    _Panel(
      u: faceLen * 0.54,
      z: 36,
      w: faceLen * 0.12,
      h: 5,
      color: const Color(0xFFB54C3C),
      bias: 0.09,
    ),
  ];
  _addRectBlock(
    items,
    f,
    rect,
    0,
    baseH,
    body,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  // Bottle collar and translucent water jug.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 6.0,
    z0: baseH,
    z1: baseH + 4,
    color: const Color(0xFF4B7CA0),
    topColor: const Color(0xFF7EB3D8),
    segments: 12,
  );
  final jugR = (math.min(rect.width, rect.height) * 0.3).clamp(11.0, 20.0);
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: jugR * 0.52,
    radiusTop: jugR,
    z0: baseH + 4,
    z1: baseH + 10,
    color: const Color(0xFF6FB2E0),
    topColor: const Color(0xFFA9D8F5),
    segments: 16,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: jugR,
    radiusTop: jugR * 0.72,
    z0: baseH + 10,
    z1: baseH + 30,
    color: const Color(0xFF7CBCE8),
    topColor: const Color(0xFFBDE2FA),
    segments: 16,
    drawTop: true,
  );
  return baseH + 30;
}

void _addOvalBasin(
  List<_Item> items,
  _Frame f, {
  required double cx,
  required double cy,
  required double rx,
  required double ry,
  required double z0,
  required double z1,
  required Color rim,
  required Color water,
  double rimW = 8,
  int segments = 24,
}) {
  final cam = f.cam;
  for (var i = 0; i < segments; i++) {
    final a0 = i * 2 * math.pi / segments;
    final a1 = (i + 1) * 2 * math.pi / segments;
    final am = (a0 + a1) / 2;
    var nx = math.cos(am) / math.max(rx, 1);
    var ny = math.sin(am) / math.max(ry, 1);
    final nl = math.sqrt(nx * nx + ny * ny);
    nx /= nl;
    ny /= nl;
    if ((cam.x - cx) * nx + (cam.y - cy) * ny <= 0) continue;
    final p0 = (cx + math.cos(a0) * rx, cy + math.sin(a0) * ry);
    final p1 = (cx + math.cos(a1) * rx, cy + math.sin(a1) * ry);
    final shade = (0.78 + 0.14 * ny + 0.06 * nx).clamp(0.62, 1.0);
    final midx = (p0.$1 + p1.$1) / 2;
    final midy = (p0.$2 + p1.$2) / 2;
    _addWorldPoly(
      items,
      f,
      [
        (p0.$1, p0.$2, z0),
        (p1.$1, p1.$2, z0),
        (p1.$1, p1.$2, z1),
        (p0.$1, p0.$2, z1),
      ],
      _shaded(rim, shade),
      sortDepth: cam.depthOf(midx, midy),
    );
  }
  final rimLight = _tone(rim, 0.18);
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: rx,
    z: z1,
    color: rimLight,
    segments: segments,
    squashY: ry / rx,
    bias: 0.04,
  );
  final irx = math.max(4.0, rx - rimW);
  final iry = math.max(3.0, ry - rimW);
  final dent = _tone(rim, -0.28);
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: irx + 2,
    z: z1 + 0.15,
    color: dent,
    segments: segments,
    squashY: iry / irx,
    bias: 0.06,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: irx,
    z: z1 + 0.22,
    color: water,
    segments: segments,
    squashY: iry / irx,
    bias: 0.08,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx - irx * 0.22,
    cy: cy - iry * 0.2,
    radius: irx * 0.3,
    z: z1 + 0.26,
    color: _mix(water, Colors.white, 0.38),
    segments: 14,
    squashY: 0.42,
    bias: 0.1,
  );
}

double _addInteriorWaterFeature(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final rx = math.min(rect.width / 2, 95.0);
  final ry = math.min(rect.height / 2, 75.0);
  if (label.contains('FOUNTAIN')) {
    final stone = const Color(0xFFB8B4AB);
    final water = const Color(0xFF6FB7E8);
    _addOvalBasin(
      items,
      f,
      cx: cx,
      cy: cy,
      rx: rx * 0.92,
      ry: ry * 0.92,
      z0: 0,
      z1: 15,
      rim: stone,
      water: water,
      rimW: 10,
    );
    // Central pedestal and upper bowl.
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: 10,
      radiusTop: 7,
      z0: 15,
      z1: 38,
      color: stone,
      topColor: _tone(stone, 0.15),
      segments: 14,
    );
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: 14,
      radiusTop: 30,
      z0: 38,
      z1: 46,
      color: stone,
      topColor: _tone(water, 0.2),
      segments: 18,
    );
    // Water jet and spray.
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: 2.6,
      radiusTop: 1.6,
      z0: 46,
      z1: 64,
      color: const Color(0xFFBFE6FA),
      topColor: Colors.white,
      segments: 8,
    );
    _addSphere(
      items,
      f,
      cx,
      cy,
      66,
      6.5,
      const Color(0xFFDDF2FF),
      highlight: 0.9,
      bias: 0.25,
    );
    final rnd = math.Random(_propSeed(prop));
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + 0.3;
      final rr = 15 + rnd.nextDouble() * 8;
      _addSphere(
        items,
        f,
        cx + math.cos(a) * rr,
        cy + math.sin(a) * rr * 0.75,
        58 + rnd.nextDouble() * 5,
        2.6,
        const Color(0xFFDDF2FF),
        highlight: 0.8,
        bias: 0.25,
      );
    }
    return 72;
  }
  // Pond / indoor water / shore basin.
  final isShore = label.contains('SHORE');
  final rim = isShore
      ? _mix(body, const Color(0xFFE0C48A), 0.5)
      : _mix(body, const Color(0xFF8B8F8A), 0.55);
  final water = _mix(body, const Color(0xFF4A9BD8), 0.42);
  final useRx = rx * 0.95;
  final useRy = ry * 0.95;
  _addOvalBasin(
    items,
    f,
    cx: cx,
    cy: cy,
    rx: useRx,
    ry: useRy,
    z0: 0,
    z1: 10,
    rim: rim,
    water: water,
    rimW: math.min(9.0, ry * 0.24),
  );
  final rnd = math.Random(_propSeed(prop));
  // Rocks around the rim.
  for (var i = 0; i < 7; i++) {
    final a = i * 2 * math.pi / 7 + 0.5;
    final rxp = cx + math.cos(a) * useRx * 0.94;
    final ryp = cy + math.sin(a) * useRy * 0.94;
    final rad = 5.0 + rnd.nextDouble() * 3.5;
    _addSphere(
      items,
      f,
      rxp,
      ryp,
      8 + rad * 0.4,
      rad,
      _mix(rim, const Color(0xFF8C8F8A), 0.45),
      highlight: 0.45,
      bias: 0.22,
    );
  }
  // Lily pads on the water surface.
  final padCol = _mix(const Color(0xFF3E8B4A), body, 0.2);
  for (var i = 0; i < 4; i++) {
    final lx = cx + (rnd.nextDouble() - 0.5) * useRx * 0.9;
    final ly = cy + (rnd.nextDouble() - 0.5) * useRy * 0.7;
    _addGroundDisc(
      items,
      f,
      cx: lx,
      cy: ly,
      radius: 5.0 + rnd.nextDouble() * 3,
      z: 10.8,
      color: padCol,
      segments: 10,
      squashY: 0.8,
      bias: 0.18 + i * 0.01,
    );
  }
  return 14;
}

// ---------------------------------------------------------------------------
// Small set pieces: umbrella, queue, pier, cat, bike, surfboard
// ---------------------------------------------------------------------------

double _addInteriorUmbrella(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final r = math.min(rect.width, rect.height) * 0.42;
  const steel = Color(0xFF6B625A);
  // Weighted base and pole.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 9,
    z0: 0,
    z1: 3.5,
    color: steel,
    topColor: const Color(0xFF8A8076),
    segments: 12,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 2.4,
    z0: 3.5,
    z1: 66,
    color: steel,
    topColor: const Color(0xFFE8E2D8),
    segments: 8,
  );
  // Canopy cone with a lighter scalloped rim band.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: r,
    radiusTop: 4,
    z0: 58,
    z1: 78,
    color: body,
    topColor: _mix(body, Colors.white, 0.25),
    segments: 16,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: r + 1.5,
    radiusTop: r + 0.5,
    z0: 53,
    z1: 58,
    color: _mix(body, Colors.white, 0.28),
    segments: 16,
    drawTop: false,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    80,
    3.0,
    const Color(0xFFE8E2D8),
    highlight: 0.8,
  );
  return 82;
}

double _addInteriorQueue(List<_Item> items, _Frame f, Rect rect, Color body) {
  const n = 4;
  const postH = 34.0;
  const steel = Color(0xFF6E7A86);
  final steelLight = _tone(steel, 0.22);
  final belt = _mix(body, const Color(0xFF2E3A4A), 0.55);
  final cy = rect.center.dy;
  final xs = [
    for (var i = 0; i < n; i++) rect.left + 8 + i * (rect.width - 16) / (n - 1),
  ];
  for (final x in xs) {
    _addCylinder(
      items,
      f,
      cx: x,
      cy: cy,
      radius: 8.5,
      z0: 0,
      z1: 3,
      color: steel,
      topColor: steelLight,
      segments: 12,
    );
    _addCylinder(
      items,
      f,
      cx: x,
      cy: cy,
      radius: 2.6,
      z0: 3,
      z1: postH,
      color: steel,
      topColor: steelLight,
      segments: 10,
    );
    _addSphere(items, f, x, cy, postH + 2, 4.0, _tone(steel, 0.16));
  }
  for (var i = 0; i < n - 1; i++) {
    final x0 = xs[i] + 4;
    final x1 = xs[i + 1] - 4;
    if (x1 - x0 < 4) continue;
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(x0, cy - 0.9, x1, cy + 0.9),
      postH * 0.68,
      postH * 0.68 + 5,
      belt,
      topColor: _tone(belt, 0.22),
      cornice: _tone(belt, 0.15),
      corniceH: 1.5,
      depthBias: 0.06,
    );
  }
  return postH + 6;
}

double _addInteriorPier(List<_Item> items, _Frame f, Rect rect, Color body) {
  final wood = _mix(body, const Color(0xFF8C6239), 0.35);
  final dark = _tone(wood, -0.3);
  final light = _tone(wood, 0.18);
  _addRectBlock(
    items,
    f,
    rect,
    0,
    9,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 2.5,
    plinth: dark,
    plinthH: 4,
    finish: _WallFinish.wood,
  );
  const pw = 6.0;
  final xs = [rect.left + 5, rect.center.dx - pw / 2, rect.right - 5 - pw];
  final ys = [rect.top + 4, rect.bottom - 4 - pw];
  for (final x in xs) {
    for (final y in ys) {
      _addRectBlock(
        items,
        f,
        Rect.fromLTWH(x, y, pw, pw),
        0,
        28,
        wood,
        topColor: light,
        cornice: light,
        corniceH: 2,
        plinth: dark,
        plinthH: 4,
        depthBias: 0.04,
      );
    }
  }
  for (final ry in [rect.top + 4, rect.bottom - 4 - pw]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(rect.left + 5, ry, rect.right - 5, ry + pw),
      22,
      26,
      wood,
      topColor: light,
      cornice: light,
      corniceH: 2,
      depthBias: 0.06,
    );
  }
  return 28;
}

double _addInteriorCat(List<_Item> items, _Frame f, Rect rect, Color body) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final fur = _mix(body, const Color(0xFF9A8B7E), 0.35);
  final light = _mix(fur, Colors.white, 0.32);
  // Round pet cushion.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: math.min(rect.width, rect.height) * 0.42,
    z0: 0,
    z1: 5,
    color: _mix(body, const Color(0xFF8E5B4A), 0.4),
    topColor: _mix(body, const Color(0xFFB37B66), 0.5),
    segments: 18,
  );
  // Curled body, head, ears and tail.
  _addSphere(items, f, cx, cy + 2, 18, 15, fur, highlight: 0.55);
  _addSphere(items, f, cx, cy - 8, 31, 11, fur, highlight: 0.6);
  _addSphere(items, f, cx, cy - 13, 28, 5.2, light, highlight: 0.3);
  for (final dx in [-6.5, 6.5]) {
    _addCylinder(
      items,
      f,
      cx: cx + dx,
      cy: cy - 8,
      radius: 4.0,
      radiusTop: 0.5,
      z0: 38,
      z1: 48,
      color: fur,
      topColor: light,
      segments: 8,
    );
  }
  _addSphere(items, f, cx + 13, cy + 8, 8, 5.0, fur, highlight: 0.4);
  _addSphere(items, f, cx + 19, cy + 3, 11, 4.0, fur, highlight: 0.4);
  return 50;
}

double _addInteriorBike(List<_Item> items, _Frame f, Rect rect, Color body) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final wheelR = math.min(rect.height * 0.32, 18.0);
  final wx = rect.width * 0.28;
  final xr = cx - wx;
  final xf = cx + wx;
  final metal = _tone(body, 0.22);
  final tire = _tone(body, -0.15);
  final sortD = f.cam.depthOf(cx, cy);
  for (final x in [xr, xf]) {
    _addDisc3D(
      items,
      f,
      center: (x, cy, wheelR + 1),
      ux: 1,
      uy: 0,
      radius: wheelR,
      color: tire,
      strokeColor: metal,
      strokeWidth: 2.4,
      bias: 0.2,
      sortDepth: sortD,
      segments: 18,
    );
    _addDisc3D(
      items,
      f,
      center: (x, cy, wheelR + 1),
      ux: 1,
      uy: 0,
      radius: wheelR * 0.24,
      color: metal,
      bias: 0.26,
      sortDepth: sortD,
      segments: 10,
    );
  }
  final bb = (cx, cy, 17.0);
  final seatJ = (xr + (xf - xr) * 0.4, cy, 40.0);
  final headJ = (xr + (xf - xr) * 0.74, cy, 38.0);
  final yF = cy - 0.6;
  void frame(List<_P3> pts) => _addPolyline3D(
    items,
    f,
    pts,
    color: metal,
    widthWorld: 2.8,
    bias: 0.3,
    sortDepth: sortD,
  );
  frame([(xr, yF, wheelR + 1), (bb.$1, yF - 0.3, bb.$3), seatJ]);
  frame([(bb.$1, yF - 0.3, bb.$3), headJ, (xf, yF, wheelR + 1)]);
  frame([seatJ, headJ]);
  frame([(xr, yF, wheelR + 1), seatJ]);
  // Seat and handlebar.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(seatJ.$1, cy), width: 16, height: 6),
    40,
    44,
    _tone(body, 0.05),
    topColor: _tone(body, 0.2),
    cornice: _tone(body, 0.15),
    corniceH: 1.5,
    depthBias: 0.1,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(headJ.$1 + 2, cy - 2), width: 4, height: 14),
    38,
    41,
    metal,
    topColor: _tone(metal, 0.25),
    depthBias: 0.12,
  );
  return 46;
}

double _addInteriorSurfboard(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  // Low wooden stand.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: Offset(cx, cy),
      width: rect.width * 0.5,
      height: rect.height * 0.28,
    ),
    0,
    8,
    const Color(0xFF7A5A3A),
    topColor: const Color(0xFF94704C),
    cornice: const Color(0xFF94704C),
    corniceH: 2,
    plinth: const Color(0xFF4E3420),
    plinthH: 3,
  );
  final boardH = math.min(rect.height * 0.82, 128.0);
  final boardW = math.min(rect.width * 0.34, 22.0);
  final centerZ = boardH * 0.5 + 7;
  final y = cy + 4;
  final vScale = boardH / (boardW * 2);
  // Back thickness shadow, body, centre stringer stripe.
  _addDisc3D(
    items,
    f,
    center: (cx + 1.4, y + 2.0, centerZ),
    ux: 1,
    uy: 0,
    radius: boardW,
    vScale: vScale,
    color: _tone(body, -0.28),
    segments: 20,
    bias: 0.1,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, y, centerZ),
    ux: 1,
    uy: 0,
    radius: boardW,
    vScale: vScale,
    color: _mix(body, Colors.white, 0.24),
    segments: 20,
    bias: 0.16,
    strokeColor: _tone(body, -0.18),
    strokeWidth: 2.0,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, y - 0.6, centerZ),
    ux: 1,
    uy: 0,
    radius: boardW * 0.16,
    vScale: (boardH * 0.8) / (boardW * 0.32),
    color: _tone(body, -0.16),
    segments: 14,
    bias: 0.2,
  );
  return centerZ + boardH / 2;
}

double _addInteriorLaundry(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final metal = _mix(body, const Color(0xFFDDE3E7), 0.55);
  final dark = _tone(metal, -0.32);
  final light = _tone(metal, 0.22);
  final n = rect.width > 100 ? 2 : 1;
  const gap = 4.0;
  final mw = (rect.width - gap * (n - 1)) / n;
  const h = 74.0;
  final rnd = math.Random(_propSeed(prop));
  for (var i = 0; i < n; i++) {
    final r = Rect.fromLTWH(
      rect.left + i * (mw + gap),
      rect.top,
      mw,
      rect.height,
    );
    final faceLen = r.width;
    final ringCol = i.isEven ? _tone(metal, 0.1) : _tone(metal, -0.06);
    final panels = <_Panel>[
      // Top control fascia.
      _Panel(
        u: 3,
        z: h - 15,
        w: faceLen - 6,
        h: 11,
        color: _tone(metal, 0.08),
        bias: 0.06,
      ),
      _Panel(
        u: 6,
        z: h - 11,
        w: faceLen * 0.34,
        h: 4.5,
        color: dark,
        bias: 0.08,
      ),
      _Panel(
        u: faceLen * 0.68,
        z: h - 12,
        w: 5.5,
        h: 6.5,
        color: light,
        bias: 0.08,
      ),
      _Panel(
        u: faceLen * 0.52,
        z: h - 10.5,
        w: 6,
        h: 2.4,
        color: const Color(0xFF7FE6A8),
        bias: 0.09,
      ),
      // Detergent drawer.
      _Panel(
        u: 6,
        z: h - 21,
        w: faceLen * 0.3,
        h: 2.6,
        color: dark,
        bias: 0.07,
      ),
      // Door rim.
      _Panel(
        u: faceLen * 0.12,
        z: 14,
        w: faceLen * 0.76,
        h: 38,
        color: ringCol,
        bias: 0.055,
      ),
    ];
    _addRectBlock(
      items,
      f,
      r,
      0,
      h,
      metal,
      topColor: light,
      cornice: light,
      corniceH: 3,
      plinth: dark,
      plinthH: 5,
      panels: {_BoxSide.right: panels, _BoxSide.left: panels},
      depthBias: 0.02 * i,
    );
    final portholeR = math.min(faceLen * 0.27, 20.0);
    for (final side in [r.bottom + 0.6, r.top - 0.6]) {
      _addDisc3D(
        items,
        f,
        center: (r.center.dx, side, 34),
        ux: 1,
        uy: 0,
        radius: portholeR,
        color: ringCol,
        strokeColor: dark,
        strokeWidth: 2.6,
        segments: 18,
        bias: 0.3 + i * 0.02,
      );
      _addDisc3D(
        items,
        f,
        center: (r.center.dx, side + (side < r.center.dy ? -0.3 : 0.3), 34),
        ux: 1,
        uy: 0,
        radius: portholeR * 0.74,
        color: const Color(0xFF2B3F52),
        segments: 16,
        bias: 0.36 + i * 0.02,
      );
      _addDisc3D(
        items,
        f,
        center: (
          r.center.dx - portholeR * 0.24,
          side + (side < r.center.dy ? -0.4 : 0.4),
          34 + portholeR * 0.24,
        ),
        ux: 1,
        uy: 0,
        radius: portholeR * 0.28,
        color: const Color(0x66BFE2F5),
        segments: 12,
        bias: 0.4 + i * 0.02,
      );
    }
    // Door handle.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(
        r.center.dx + portholeR,
        r.bottom - 1,
        r.center.dx + portholeR + 5,
        r.bottom + 2,
      ),
      30,
      38,
      light,
      topColor: Colors.white,
      cornice: light,
      corniceH: 1.5,
      depthBias: 0.12,
      drawTop: false,
    );
    // A few soap bubbles hovering at the glass on the first machine.
    if (i == 0 && rnd.nextDouble() > 0.3) {
      for (var b = 0; b < 3; b++) {
        _addSphere(
          items,
          f,
          r.center.dx - portholeR * 0.3 + b * portholeR * 0.26,
          r.center.dy + (r.center.dy >= rect.center.dy ? 0 : 0),
          29 + (b.isEven ? 2 : 5),
          2.2 + b * 0.5,
          const Color(0xAAFFFFFF),
          bias: 0.5,
        );
      }
    }
  }
  return 78;
}

double _addInteriorMachineUnit(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
) {
  final steel = _mix(body, const Color(0xFF7D858C), 0.42);
  final dark = _tone(steel, -0.34);
  final light = _tone(steel, 0.2);
  final cx = rect.center.dx;
  final cy = rect.center.dy;

  // Skid / mounting pallet.
  _addRectBlock(
    items,
    f,
    _insetRect(rect, 2, rect.height * 0.16),
    0,
    6,
    _tone(dark, -0.2),
    topColor: dark,
    plinth: const Color(0xFF2B2F33),
    plinthH: 3,
  );

  if (label.contains('OIL DRUM')) {
    final drumR = math.min(rect.width, rect.height) * 0.36;
    final drum = _mix(body, const Color(0xFFB5482E), 0.5);
    final drumLight = _mix(drum, Colors.white, 0.24);
    const z0 = 6.0;
    const segH = 18.0;
    for (var i = 0; i < 3; i++) {
      final za = z0 + i * segH;
      _addCylinder(
        items,
        f,
        cx: cx,
        cy: cy,
        radius: drumR * (i == 1 ? 0.97 : 1.0),
        z0: za,
        z1: za + segH,
        color: i.isEven ? drum : _tone(drum, -0.06),
        topColor: i == 2 ? drumLight : _tone(drum, -0.14),
        segments: 20,
        drawTop: i == 2,
      );
    }
    // Rim and bung cap on top.
    _addGroundDisc(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: drumR * 0.8,
      z: z0 + segH * 3,
      color: _tone(drum, -0.34),
      segments: 20,
      bias: 0.16,
    );
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: drumR * 0.16,
      z0: z0 + segH * 3,
      z1: z0 + segH * 3 + 3,
      color: _tone(steel, 0.1),
      topColor: light,
      segments: 12,
    );
    return 6 + segH * 3 + 3;
  }

  if (label.contains('PUMP')) {
    // Horizontal pump housing: motor box, volute disc, pipes and gauge.
    final housing = Rect.fromLTRB(
      rect.left + rect.width * 0.12,
      rect.top + rect.height * 0.2,
      rect.right - rect.width * 0.12,
      rect.bottom - rect.height * 0.2,
    );
    final fins = <_Panel>[
      for (var i = 0; i < 5; i++)
        _Panel(
          u: housing.width * (0.14 + i * 0.16),
          z: 16,
          w: 3.4,
          h: 28,
          color: dark,
          bias: 0.07,
        ),
      _Panel(
        u: 5,
        z: 44,
        w: housing.width - 10,
        h: 3,
        color: light,
        bias: 0.06,
      ),
    ];
    _addRectBlock(
      items,
      f,
      housing,
      6,
      50,
      steel,
      topColor: light,
      cornice: light,
      corniceH: 3,
      plinth: dark,
      plinthH: 4,
      panels: {_BoxSide.right: fins, _BoxSide.left: fins},
    );
    // Volute at the east end.
    _addDisc3D(
      items,
      f,
      center: (housing.right + 3, cy, 26),
      ux: 0,
      uy: 1,
      radius: 15,
      color: _tone(steel, 0.06),
      strokeColor: dark,
      strokeWidth: 2.2,
      segments: 18,
      bias: 0.2,
    );
    _addDisc3D(
      items,
      f,
      center: (housing.right + 3.4, cy, 26),
      ux: 0,
      uy: 1,
      radius: 6,
      color: dark,
      segments: 12,
      bias: 0.26,
    );
    // Vertical outlet pipe with flange.
    _addCylinder(
      items,
      f,
      cx: housing.right - 8,
      cy: cy,
      radius: 3.6,
      z0: 50,
      z1: 68,
      color: _tone(steel, 0.16),
      topColor: light,
      segments: 12,
    );
    _addCylinder(
      items,
      f,
      cx: housing.right - 8,
      cy: cy,
      radius: 6.0,
      z0: 60,
      z1: 63,
      color: steel,
      topColor: light,
      segments: 12,
      drawTop: false,
    );
    // Pressure gauge on the motor front.
    final gx = housing.center.dx - housing.width * 0.16;
    final gy = housing.bottom + 0.8;
    _addDisc3D(
      items,
      f,
      center: (gx, gy, 36),
      ux: 1,
      uy: 0,
      radius: 6.2,
      color: const Color(0xFFF2EFE6),
      strokeColor: dark,
      strokeWidth: 2.0,
      segments: 14,
      bias: 0.28,
    );
    _addPolyline3D(
      items,
      f,
      [(gx - 2.4, gy + 0.2, 33.6), (gx + 2.4, gy + 0.2, 39.0)],
      color: const Color(0xFFB4362A),
      widthWorld: 1.6,
      bias: 0.34,
      sortDepth: f.cam.depthOf(gx, gy),
    );
    // Valve wheel on the inlet pipe.
    _addCylinder(
      items,
      f,
      cx: housing.left + 6,
      cy: cy,
      radius: 3.4,
      z0: 50,
      z1: 60,
      color: _tone(steel, 0.12),
      topColor: light,
      segments: 10,
    );
    _addDisc3D(
      items,
      f,
      center: (housing.left + 6, cy - 3, 61),
      ux: 1,
      uy: 0,
      radius: 7.5,
      color: const Color(0xFFB8433A),
      strokeColor: const Color(0xFF6E231D),
      strokeWidth: 2.0,
      segments: 14,
      bias: 0.24,
    );
    return 70;
  }

  // Compressor: vertical receiver tank with dome top, motor and pipes.
  final tankR = math.min(rect.width, rect.height) * 0.32;
  final tank = _mix(body, const Color(0xFF4E7A8E), 0.42);
  final tankLight = _mix(tank, Colors.white, 0.26);
  const tankH = 46.0;
  final tcx = cx - rect.width * 0.06;
  final tcy = cy + rect.height * 0.04;
  _addCylinder(
    items,
    f,
    cx: tcx,
    cy: tcy,
    radius: tankR,
    z0: 6,
    z1: 6 + tankH,
    color: tank,
    topColor: tankLight,
    segments: 20,
    drawTop: false,
  );
  _addSphere(
    items,
    f,
    tcx,
    tcy,
    6 + tankH,
    tankR,
    tank,
    rim: _tone(tank, -0.3),
    highlight: 0.7,
  );
  // Band straps around the tank.
  for (final z in [18.0, 36.0]) {
    _addGroundDisc(
      items,
      f,
      cx: tcx,
      cy: tcy,
      radius: tankR * 1.03,
      z: z,
      color: _tone(tank, -0.3),
      segments: 20,
      bias: 0.02,
    );
  }
  // Motor / compressor head on top beside the tank.
  final headRect = Rect.fromCenter(
    center: Offset(cx + rect.width * 0.2, cy + rect.height * 0.02),
    width: rect.width * 0.26,
    height: rect.height * 0.34,
  );
  final headPanels = <_Panel>[
    for (var i = 0; i < 4; i++)
      _Panel(
        u: 4 + i * (headRect.width - 8) / 4,
        z: 54,
        w: 3,
        h: 16,
        color: dark,
        bias: 0.08,
      ),
  ];
  _addRectBlock(
    items,
    f,
    headRect,
    6 + tankH + 4,
    78,
    _tone(steel, -0.04),
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 3,
    panels: {_BoxSide.right: headPanels, _BoxSide.left: headPanels},
  );
  // Discharge pipe and pressure gauge.
  _addPolyline3D(
    items,
    f,
    [
      (tcx, tcy, 6 + tankH + tankR),
      (tcx, tcy - 6, 86),
      (cx + rect.width * 0.16, cy + rect.height * 0.02 - 6, 86),
    ],
    color: _tone(steel, 0.14),
    widthWorld: 4.0,
    bias: 0.1,
  );
  _addDisc3D(
    items,
    f,
    center: (cx + rect.width * 0.2, headRect.bottom + 0.8, 68),
    ux: 1,
    uy: 0,
    radius: 5.4,
    color: const Color(0xFFF2EFE6),
    strokeColor: dark,
    strokeWidth: 2.0,
    segments: 12,
    bias: 0.24,
  );
  return 88;
}

double _addInteriorStall(
  List<_Item> items,
  _Frame f,
  Rect rect,
  Color body,
  String label,
  InteriorProp prop,
) {
  final wood = _propWood(body);
  final dark = _tone(wood, -0.32);
  final light = _tone(wood, 0.18);
  final accent = _mix(body, const Color(0xFFE2574C), 0.42);
  final accentLight = _mix(accent, Colors.white, 0.42);
  final isTickets = label.contains('TICKETS');
  final isPrize = label.contains('PRIZE');
  final rnd = math.Random(_propSeed(prop));

  // Counter cabinet along the front (south) side.
  final counterD = math.min(rect.height * 0.36, 42.0);
  final counter = Rect.fromLTRB(
    rect.left,
    rect.bottom - counterD,
    rect.right,
    rect.bottom,
  );
  final panels = _cabinetDoorPanels(
    counter.width,
    body: wood,
    z0: 5,
    z1: 27,
    bays: math.max(2, (counter.width / 46).round()),
    handleColor: const Color(0xFFD9C7A6),
  );
  _addRectBlock(
    items,
    f,
    counter,
    0,
    32,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: panels, _BoxSide.left: panels},
  );
  final counterTop = Rect.fromLTRB(
    counter.left - 3,
    counter.top - 3,
    counter.right + 3,
    counter.bottom + 3,
  );
  _addRectBlock(
    items,
    f,
    counterTop,
    32,
    38,
    _mix(body, const Color(0xFFEADCC4), 0.3),
    topColor: _mix(body, const Color(0xFFF4EAD8), 0.42),
    cornice: accentLight,
    corniceH: 2.5,
    depthBias: 0.04,
  );

  // Back display wall behind the counter.
  final backD = math.min(rect.height * 0.2, 24.0);
  final backRect = Rect.fromLTRB(
    rect.left + 2,
    rect.top,
    rect.right - 2,
    rect.top + backD,
  );
  final bw = backRect.width;
  final displayPanels = <_Panel>[
    _Panel(
      u: 3,
      z: 12,
      w: bw - 6,
      h: 66,
      color: _tone(wood, -0.42),
      bias: 0.05,
    ),
  ];
  if (isPrize) {
    for (var level = 0; level < 3; level++) {
      final zBase = 16.0 + level * 18.0;
      displayPanels.add(
        _Panel(u: 3, z: zBase, w: bw - 6, h: 2.4, color: light, bias: 0.08),
      );
      var u = 8.0;
      while (u < bw - 14) {
        final w = 6 + rnd.nextDouble() * 6;
        final hh = 7 + rnd.nextDouble() * 6;
        final col = _shelfItemColor(rnd);
        displayPanels.add(
          _Panel(u: u, z: zBase + 2.4, w: w, h: hh, color: col, bias: 0.1),
        );
        u += w + 3 + rnd.nextDouble() * 2;
      }
    }
    // Big plush toys perched on the top shelf.
    for (var i = 0; i < 4; i++) {
      final plushX = backRect.left + bw * (0.16 + i * 0.22);
      final col = _shelfItemColor(rnd);
      final py = backRect.top + backD + 1;
      _addSphere(items, f, plushX, py, 70, 8.5, col, highlight: 0.6);
      _addSphere(items, f, plushX - 5, py + 0.4, 78, 4.6, _tone(col, -0.1));
      _addSphere(items, f, plushX + 5, py + 0.4, 78, 4.6, _tone(col, -0.1));
    }
  } else if (isTickets) {
    // Ticket rolls and a rate board.
    final rollCols = [
      Colors.white,
      const Color(0xFFFFD966),
      const Color(0xFFE8A33D),
    ];
    for (var i = 0; i < 3; i++) {
      final col = rollCols[i];
      _addCylinder(
        items,
        f,
        cx: backRect.left + bw * (0.24 + i * 0.24),
        cy: backRect.top + 10,
        radius: 6.0,
        z0: 38,
        z1: 44,
        color: _tone(col, -0.1),
        topColor: col,
        segments: 14,
      );
    }
    for (var i = 0; i < 4; i++) {
      displayPanels.add(
        _Panel(
          u: 12,
          z: 58 + i * 4.8,
          w: bw * (0.4 + rnd.nextDouble() * 0.32),
          h: 1.8,
          color: Colors.white.withValues(alpha: 0.78),
          bias: 0.1,
        ),
      );
    }
  } else {
    // Vendor stock: jars, boxes and produce.
    for (var level = 0; level < 2; level++) {
      final zBase = 20.0 + level * 24.0;
      displayPanels.add(
        _Panel(u: 3, z: zBase, w: bw - 6, h: 2.4, color: light, bias: 0.08),
      );
      var u = 8.0;
      while (u < bw - 18) {
        final w = 9 + rnd.nextDouble() * 8;
        final hh = 12 + rnd.nextDouble() * 7;
        final col = _shelfItemColor(rnd);
        displayPanels.add(
          _Panel(u: u, z: zBase + 2.4, w: w, h: hh, color: col, bias: 0.1),
        );
        displayPanels.add(
          _Panel(
            u: u + 1.5,
            z: zBase + 2.4 + hh * 0.6,
            w: w - 3,
            h: 1.6,
            color: Colors.white.withValues(alpha: 0.35),
            bias: 0.12,
          ),
        );
        u += w + 5;
      }
    }
  }
  _addRectBlock(
    items,
    f,
    backRect,
    0,
    86,
    wood,
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    panels: {_BoxSide.right: displayPanels, _BoxSide.left: displayPanels},
    depthBias: 0.01,
  );

  // Corner posts holding up the canopy.
  for (final px in [rect.left + 3, rect.right - 9]) {
    for (final py in [rect.top + 4, rect.bottom - 13]) {
      _addRectBlock(
        items,
        f,
        Rect.fromLTWH(px, py, 6, 9),
        0,
        96,
        wood,
        topColor: light,
        cornice: light,
        corniceH: 2,
        plinth: dark,
        plinthH: 4,
        depthBias: 0.03,
      );
    }
  }

  // Striped canopy: alternating fascia panels and a top slab.
  final canopy = Rect.fromLTRB(
    rect.left - 5,
    rect.top - 4,
    rect.right + 5,
    rect.bottom + 5,
  );
  final stripes = math.max(4, (canopy.width / 22).round());
  final sw = canopy.width / stripes;
  final stripePanels = <_Panel>[
    for (var i = 0; i < stripes; i++)
      _Panel(
        u: i * sw,
        z: 86,
        w: sw,
        h: 13,
        color: i.isEven ? accent : Colors.white,
        bias: 0.06,
      ),
    // Scalloped lower edge.
    for (var i = 0; i < stripes; i++)
      _Panel(
        u: i * sw + sw * 0.18,
        z: 83.5,
        w: sw * 0.64,
        h: 3.0,
        color: i.isEven ? accentLight : const Color(0xFFF2EDE3),
        bias: 0.09,
      ),
  ];
  _addRectBlock(
    items,
    f,
    canopy,
    86,
    99,
    accent,
    topColor: accentLight,
    cornice: accentLight,
    corniceH: 3,
    panels: {
      _BoxSide.right: stripePanels,
      _BoxSide.left: stripePanels,
      _BoxSide.front: stripePanels,
      _BoxSide.back: stripePanels,
    },
    depthBias: 0.02,
  );

  // Sign board standing on the canopy front.
  final signW = math.min(rect.width * 0.56, 84.0);
  final signRect = Rect.fromCenter(
    center: Offset(rect.center.dx, canopy.bottom + 1.2),
    width: signW,
    height: 5.0,
  );
  final signText = isTickets
      ? 'TICKETS'
      : isPrize
      ? 'PRIZES'
      : label.contains('FOOD CRT')
      ? 'FOOD COURT'
      : (prop.label ?? 'STALL').toUpperCase();
  final signPanels = <_Panel>[
    _Panel(
      u: 3,
      z: 93,
      w: signW - 6,
      h: 12,
      color: _tone(body, -0.28),
      bias: 0.06,
    ),
  ];
  _addRectBlock(
    items,
    f,
    signRect,
    90,
    109,
    accent,
    topColor: accentLight,
    cornice: accentLight,
    corniceH: 3,
    panels: {_BoxSide.right: signPanels, _BoxSide.left: signPanels},
    depthBias: 0.08,
  );
  _addLabel(
    items,
    f,
    rect.center.dx,
    rect.bottom + 3,
    114,
    signText,
    worldHeight: 8,
    maxDistance: 900,
    background: Colors.transparent,
    weight: FontWeight.w800,
    minPx: 7,
    maxPx: 11,
  );

  // Counter-top till / bell / ticket tray.
  if (isTickets) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(counter.center.dx, counter.center.dy),
        width: 22,
        height: 14,
      ),
      38,
      46,
      _tone(wood, -0.12),
      topColor: light,
      cornice: light,
      corniceH: 2,
      plinth: dark,
      plinthH: 2,
      depthBias: 0.08,
    );
  } else {
    final bellX = counter.center.dx + counter.width * 0.24;
    _addCylinder(
      items,
      f,
      cx: bellX,
      cy: counter.center.dy,
      radius: 5.5,
      z0: 38,
      z1: 42,
      color: const Color(0xFFD9B24A),
      topColor: const Color(0xFFFFE08A),
      segments: 12,
      bias: 0.08,
    );
    _addSphere(
      items,
      f,
      bellX,
      counter.center.dy,
      44,
      4.0,
      const Color(0xFFFFE08A),
      highlight: 0.9,
      bias: 0.2,
    );
  }
  return 114;
}
