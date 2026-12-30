// Layout data for the scenes *inside* the town buildings.
//
// Each location gets its own room: size, colours, furniture (props) and the
// doorway the player leaves through. The room is built by `InteriorWorld`.

/// Open-air places whose exit gate stays open to the live town. These lots
/// leave automatically when the player walks through the gate; they have no
/// "Leave ..." interaction button.
const Set<String> liveGateLotIds = {'amusement', 'beach', 'fishing'};

/// Floor finish painted under the room by `InteriorWorld`.
enum FloorStyle {
  /// Plain flat colour (the home keeps its original look).
  plain,

  /// Warm wooden floorboards.
  wood,

  /// Two-tone square tiles (diner / café look).
  checker,

  /// Square ceramic tiles with thin grout lines.
  tile,

  /// Large polished marble slabs with faint veins.
  marble,

  /// Grey workshop concrete with joints, speckles and oil marks.
  concrete,

  /// Cut grass with mowing stripes and tufts.
  grass,

  /// Warm beach sand with ripples and grains.
  sand,

  /// Stone pavers laid in offset rows (outdoor plazas).
  pavers,
}

/// How an [InteriorPath] is painted on the floor.
enum PathStyle {
  /// Plain painted lane / corridor strip.
  lane,

  /// Soft carpet runner with a border.
  carpet,

  /// Stone slab walkway.
  paver,

  /// Wooden boardwalk with planks and nails.
  boardwalk,

  /// Flat colour wash over the floor (room zones, corridors, thresholds).
  zone,
}

/// A decorative walkway / runner painted on the room floor. Purely visual:
/// it never collides and never changes where the player can walk.
class InteriorPath {
  final double x;
  final double y;
  final double w;
  final double h;
  final int color;
  final int? borderColor;
  final PathStyle style;

  const InteriorPath({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.color,
    this.borderColor,
    this.style = PathStyle.lane,
  });
}

/// Painted floor detail layered over the floor finish: safety lines, hazard
/// tape, oil stains, tire marks and warm pools of light under hanging lamps.
/// Purely visual: never collides.
enum FloorMarkKind {
  safetyLine,
  bayOutline,
  hazardTape,
  oilStain,
  tireTrack,
  lamp,
  rug,
}

class InteriorFloorMark {
  final FloorMarkKind kind;
  final double x;
  final double y;
  final double w;
  final double h;
  final int color;

  const InteriorFloorMark(
    this.kind, {
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.color = 0xFFFFC83D,
  });
}

/// One stop on an NPC's stroll. [pause] is the time in seconds spent at the
/// stop before walking on.
class InteriorNpcWaypoint {
  final double x;
  final double y;
  final double pause;

  const InteriorNpcWaypoint(this.x, this.y, {this.pause = 0.15});
}

/// A person standing or strolling inside a room. Ambient only: they never
/// block movement, but the player can talk to them for a short line.
class InteriorNpc {
  final String name;

  /// Feet position where the person stands (or the start of the walk route).
  final double x;
  final double y;

  /// End of a back-and-forth walk route. Null keeps the person standing.
  final double? walkToX;
  final double? walkToY;
  final double speed;

  final int shirt;
  final int skin;
  final int hair;

  /// Which way the person faces when standing still (+1 right, -1 left).
  final double facing;
  final String message;

  /// Extra talk lines. Each talk shows the next line in turn.
  final List<String> extraLines;

  /// A multi-stop stroll (for example workbench to bike bay). When set it
  /// replaces [walkToX]/[walkToY] and the person walks back and forth along
  /// the points, pausing at each stop.
  final List<InteriorNpcWaypoint>? route;

  const InteriorNpc({
    required this.name,
    required this.x,
    required this.y,
    this.walkToX,
    this.walkToY,
    this.speed = 44,
    this.shirt = 0xFF6D9EEB,
    this.skin = 0xFFF2C9A4,
    this.hair = 0xFF3E2C22,
    this.facing = 1,
    required this.message,
    this.extraLines = const [],
    this.route,
  });
}

/// Which part of the repair shop a seat opens in the relaxation scene.
enum RepairRelaxArea {
  /// The workbench in the back workshop.
  workbench,

  /// The waiting chairs in the service hall.
  waitingChair,
}

class InteriorProp {
  final double x;
  final double y;
  final double w;
  final double h;
  final int color;
  final String? label;

  /// Hint shown on the interact button, e.g. "Use the bed".
  final String? interactLabel;

  /// Flavour text shown when interacting (examine-style).
  final String? message;

  /// When true, interacting opens the location's action menu instead of
  /// showing [message].
  final bool opensMenu;

  /// When true, interacting makes the player sit and rest (+energy).
  /// Benches/pews/sofas/chairs are auto-detected even without this flag.
  final bool? sit;

  /// When true, interacting puts the player to sleep until next morning
  /// (full energy, clock jumps to 07:00). Used by the home bed.
  final bool sleep;

  /// When true, sitting opens the dedicated full-screen relaxation scene
  /// (the home sofa: happiness ticks up while the player unwinds) instead
  /// of the quick seat rest.
  final bool relaxScene;

  /// When set, sitting opens the relaxation scene for that part of the
  /// repair shop (the workshop workbench or the service-hall waiting chair).
  /// Uses the same display as the home sofa scene.
  final RepairRelaxArea? repairRelax;

  /// When true, sitting opens the book store reading-chair relaxation scene
  /// (the quiet nook in the manga room around the reading chair).
  final bool bookstoreRelax;

  /// Town location id when sitting opens that building's own relaxation
  /// nook (a seat with the building's venue scene behind the player).
  final String? townRelax;

  /// When true, interacting opens the full-screen wardrobe scene where the
  /// player can mix and match five tees and five shorts. Used by the home
  /// closet.
  final bool wardrobe;

  /// When true, interacting opens the full-screen TV scene.
  final bool tvScene;

  /// When true, interacting opens the cooking/pantry scene.
  final bool cookScene;

  /// When true, interacting opens the dining-table scene.
  final bool diningScene;

  /// When true, interacting opens the full-screen telescope view (the home
  /// telescope).
  final bool telescope;

  /// When true, interacting opens this building's full-screen venue scene
  /// (the hand-painted "step inside" experience for non-home locations).
  final bool venueScene;

  /// When true, interacting opens the full-screen ATM (PIN gate, withdraw,
  /// deposit, change PIN) just like the outdoor cash machine.
  final bool atm;

  /// Optional sprite art for the prop (asset file under assets/images/,
  /// e.g. 'home_bed.png'). Loaded in the background by [InteriorWorld];
  /// the flat color rect is the fallback until it arrives. When art is
  /// set, it replaces the rect + text label (the art speaks for itself).
  final String? art;

  /// Quarter-turns counter-clockwise applied to [art] when rendering
  /// (the collision rect is expected to already match the rotated
  /// footprint). 0 = upright.
  final int artTurns;

  const InteriorProp({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.color,
    this.label,
    this.interactLabel,
    this.message,
    this.opensMenu = false,
    this.sit,
    this.sleep = false,
    this.relaxScene = false,
    this.repairRelax,
    this.bookstoreRelax = false,
    this.townRelax,
    this.wardrobe = false,
    this.tvScene = false,
    this.cookScene = false,
    this.diningScene = false,
    this.telescope = false,
    this.venueScene = false,
    this.atm = false,
    this.art,
    this.artTurns = 0,
  });
}

/// A glazed window set into the room's back wall. Purely decorative:
/// windows never collide and no longer open the street view.
class InteriorWindow {
  /// Left edge, in room units along the back wall.
  final double x;

  /// Glass size (the wooden frame/casing is drawn around it).
  final double width;
  final double height;

  /// Y offset from the top of the room (clamped inside the back wall).
  final double y;

  /// Side drapes hanging beside the glass.
  final bool curtains;

  const InteriorWindow({
    required this.x,
    this.width = 250,
    this.height = 112,
    this.y = 20,
    this.curtains = true,
  });
}

/// A solid partition wall inside a room. Partitions split an open interior
/// into separate rooms; the gaps left between segments are doorways.
class InteriorWall {
  final double x;
  final double y;
  final double w;
  final double h;

  const InteriorWall({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });
}

/// A painted floor-plan room name shown on the floor of an interior
/// (for example "WARD"). Purely visual: never collides.
class InteriorRoomLabel {
  final String text;
  final double x;
  final double y;
  final double w;
  final double h;
  final int color;

  const InteriorRoomLabel({
    required this.text,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.color = 0xA67C95A4,
  });
}

class InteriorLayout {
  final String id;
  final String title;

  /// Room size in world units.
  final double width;
  final double height;

  final int floorColor;
  final int wallColor;
  final int trimColor;

  /// Width of the doorway gap in the bottom wall.
  final double doorWidth;

  final List<InteriorProp> props;

  /// Decorative windows on the back wall (drawn above the wall paint).
  final List<InteriorWindow> windows;

  /// Floor finish drawn on top of [floorColor].
  final FloorStyle floorStyle;

  /// Optional second tile colour for [FloorStyle.checker].
  final int? floorAccent;

  /// Decorative walkways / runners painted on the floor.
  final List<InteriorPath> paths;

  /// Painted floor details layered over the floor finish (oil, safety lines,
  /// hazard tape, tire marks, lamp light pools).
  final List<InteriorFloorMark> floorMarks;

  /// Interior partition walls that split the room into separate rooms.
  final List<InteriorWall> walls;

  /// Painted floor-plan room names (visual only).
  final List<InteriorRoomLabel> roomLabels;

  /// People standing or strolling inside the room.
  final List<InteriorNpc> npcs;

  final String entryMessage;
  final String exitMessage;

  const InteriorLayout({
    required this.id,
    required this.title,
    required this.floorColor,
    required this.wallColor,
    required this.trimColor,
    required this.props,
    required this.entryMessage,
    required this.exitMessage,
    this.windows = const [],
    this.floorStyle = FloorStyle.plain,
    this.floorAccent,
    this.paths = const [],
    this.floorMarks = const [],
    this.walls = const [],
    this.roomLabels = const [],
    this.npcs = const [],
    this.width = 1600,
    this.height = 1000,
    this.doorWidth = 240,
  });

  /// Where the player appears when they walk in (just inside the door).
  double get entryY => height - 96;
}

/// Returns the interior for [locationId], falling back to a plain room for
/// anything without a hand-made layout. [day] lets a room vary small daily
/// details (the repair shop's loose wrench moves each day); other rooms
/// ignore it.
InteriorLayout buildInterior(String locationId, {int day = 1}) {
  switch (locationId) {
    case 'home':
      return const InteriorLayout(
        id: 'home',
        title: 'Home',
        floorColor: 0xFFE8D5B7,
        floorStyle: FloorStyle.wood,
        floorAccent: 0xFFC99A62,
        wallColor: 0xFFE6B8AF,
        trimColor: 0xFFC79A6B,
        entryMessage: 'You step inside. It smells like home.',
        exitMessage: 'You head back outside.',
        // Sunlight through three glazed windows on the pink back wall:
        // a wide centre picture window flanked by two narrower ones.
        windows: [
          InteriorWindow(x: 330, width: 230, curtains: true),
          InteriorWindow(x: 650, width: 300, height: 120, y: 14),
          InteriorWindow(x: 1040, width: 230, curtains: true),
        ],
        // Studio-style plan read from the top-down view:
        //  - bedroom corner top-left: bed against the back wall, wardrobe
        //    down the left wall;
        //  - kitchen tucked into the top-right corner;
        //  - living zone bottom-left: TV on a media console along the left
        //    wall, sofa opposite facing it across the rug;
        //  - dining table bottom-right, beside the kitchen;
        //  - the centre lane from the door (x 680-920) to the big window
        //    stays open.
        // Every sprite rect matches its art aspect so the sprite fills the
        // footprint, and collision matches what is drawn.
        floorMarks: [
          // Soft rug in front of the sofa, tying the living corner together.
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 186,
            y: 648,
            w: 340,
            h: 300,
            color: 0xFFA9B7C9,
          ),
          // Hanging lamps: living room, dining table and bedroom corner.
          InteriorFloorMark(FloorMarkKind.lamp, x: 246, y: 430, w: 220, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1290,
            y: 545,
            w: 220,
            h: 140,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 110, y: 315, w: 180, h: 110),
        ],
        props: [
          // Standing brass telescope on its tripod, centred under the big
          // centre window. It owns the look-out view that used to belong to
          // the window.
          InteriorProp(
            x: 766,
            y: 156,
            w: 68,
            h: 84,
            color: 0xFF6B4A2E,
            label: 'TELESCOPE',
            interactLabel: 'Use the telescope',
            telescope: true,
          ),
          InteriorProp(
            x: 40,
            y: 158,
            w: 250,
            h: 183,
            color: 0xFF8E7CC3,
            label: 'BED',
            interactLabel: 'Sleep in bed',
            sleep: true,
            art: 'home_bed.png',
          ),
          InteriorProp(
            x: 40,
            y: 400,
            w: 112,
            h: 200,
            color: 0xFFA68A64,
            label: 'CLOSET',
            interactLabel: 'Open the closet',
            message: 'Five tees and five pairs of shorts, all yours.',
            wardrobe: true,
            art: 'home_closet.png',
          ),
          InteriorProp(
            x: 1318,
            y: 158,
            w: 253,
            h: 330,
            color: 0xFFB7B7B7,
            label: 'KITCHEN',
            interactLabel: 'Open Home menu',
            // Kept as the room's activity point (the generic engine menu
            // fallback), while GameScreen routes the action button to the
            // full cooking scene first.
            opensMenu: true,
            cookScene: true,
            art: 'home_kitchen.png',
          ),
          InteriorProp(
            x: 40,
            y: 674,
            w: 60,
            h: 238,
            color: 0xFF444444,
            label: 'TV',
            interactLabel: 'Turn on the TV',
            message: 'Static. The antenna needs fixing.',
            tvScene: true,
            art: 'home_tv.png',
            // Slim media console along the left wall, screen facing right.
            // The top view draws it level (see drawTopViewTv).
          ),
          InteriorProp(
            x: 520,
            y: 662,
            w: 122,
            h: 261,
            color: 0xFF6D9EEB,
            label: 'SOFA',
            interactLabel: 'Sit on the sofa',
            message: 'A couch facing an old TV set.',
            relaxScene: true,
            art: 'home_sofa.png',
            // Back to the walkway, seat facing the TV on the left wall, same
            // centre line as the TV. The top view draws it level (see
            // drawTopViewSofa).
          ),
          InteriorProp(
            x: 1300,
            y: 700,
            w: 250,
            h: 174,
            color: 0xFFC79A6B,
            label: 'TABLE',
            interactLabel: 'Look at the table',
            message: 'Dinner is served at seven.',
            diningScene: true,
            art: 'home_table.png',
          ),
        ],
      );

    case 'school':
      return const InteriorLayout(
        id: 'school',
        title: 'School',
        floorColor: 0xFFEFE3C6,
        wallColor: 0xFF6FA8DC,
        trimColor: 0xFFB45F06,
        floorStyle: FloorStyle.tile,
        entryMessage: 'Classroom 2-B. Chalk dust and quiet.',
        exitMessage: 'You walk out into the corridor.',
        // Classroom wing layout: a central hallway runs from the door to the
        // back wall, with the main classroom on the left, the library in the
        // top-right corner and the locker room in the bottom-right corner.
        roomLabels: [
          InteriorRoomLabel(
            text: 'CLASSROOM 2-B',
            x: 92,
            y: 820,
            w: 500,
            h: 34,
          ),
          InteriorRoomLabel(text: 'LIBRARY', x: 1030, y: 164, w: 456, h: 34),
          InteriorRoomLabel(text: 'LOCKERS', x: 1040, y: 594, w: 436, h: 34),
        ],
        walls: [
          InteriorWall(x: 660, y: 150, w: 20, h: 500),
          InteriorWall(x: 660, y: 760, w: 20, h: 216),
          InteriorWall(x: 920, y: 150, w: 20, h: 160),
          InteriorWall(x: 920, y: 420, w: 20, h: 280),
          InteriorWall(x: 920, y: 810, w: 20, h: 166),
          InteriorWall(x: 940, y: 560, w: 636, h: 20),
        ],
        paths: [
          InteriorPath(
            x: 680,
            y: 150,
            w: 240,
            h: 826,
            color: 0x66CFE6F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 636,
            h: 826,
            color: 0x66F5EAD0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 940,
            y: 150,
            w: 636,
            h: 410,
            color: 0x66E3DAF3,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 940,
            y: 580,
            w: 636,
            h: 396,
            color: 0x66D6EEDD,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 660,
            y: 650,
            w: 20,
            h: 110,
            color: 0x80CFE6F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 920,
            y: 310,
            w: 20,
            h: 110,
            color: 0x80CFE6F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 920,
            y: 700,
            w: 20,
            h: 110,
            color: 0x80CFE6F5,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Ms. Lim',
            x: 560,
            y: 420,
            facing: -1,
            shirt: 0xFFC27BA0,
            hair: 0xFF2E2A27,
            message: 'Class is about to start. Find a desk, okay?',
          ),
          InteriorNpc(
            name: 'Miko',
            x: 580,
            y: 520,
            facing: -1,
            shirt: 0xFF6D9EEB,
            message: 'I forgot my algebra notes again.',
          ),
          InteriorNpc(
            name: 'Jules',
            x: 1320,
            y: 400,
            facing: 1,
            shirt: 0xFF93C47D,
            message: 'The library has old books. They smell funny.',
          ),
        ],
        props: [
          InteriorProp(
            x: 180,
            y: 158,
            w: 300,
            h: 45,
            color: 0xFF2B2B2B,
            art: 'school_blackboard.png',
            label: 'BLACKBOARD',
            interactLabel: 'Read the blackboard',
            message: 'Tomorrow: long quiz on algebra.',
          ),
          InteriorProp(
            x: 240,
            y: 300,
            w: 180,
            h: 65,
            color: 0xFFB45F06,
            art: 'school_teacher_desk.png',
            label: 'TEACHER',
            interactLabel: 'Step into class',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 170,
            y: 440,
            w: 90,
            h: 60,
            color: 0xFFC79A6B,
            art: 'school_desk.png',
            label: 'DESK',
            interactLabel: 'Sit at the desk',
            message: 'Someone carved a heart into the wood.',
          ),
          InteriorProp(
            x: 170,
            y: 620,
            w: 90,
            h: 60,
            color: 0xFFC79A6B,
            art: 'school_desk.png',
            label: 'DESK',
            interactLabel: 'Sit at the desk',
            message: 'Your seat. The window seat, if you are lucky.',
          ),
          InteriorProp(
            x: 430,
            y: 440,
            w: 90,
            h: 60,
            color: 0xFFC79A6B,
            art: 'school_desk.png',
            label: 'DESK',
            interactLabel: 'Sit at the desk',
            message: 'Chewing gum under the lid. Gross.',
          ),
          InteriorProp(
            x: 430,
            y: 620,
            w: 90,
            h: 60,
            color: 0xFFC79A6B,
            art: 'school_desk.png',
            label: 'DESK',
            interactLabel: 'Sit at the desk',
            message: 'A desk by the wall.',
          ),
          InteriorProp(
            x: 1460,
            y: 730,
            w: 70,
            h: 150,
            color: 0xFF93C47D,
            art: 'school_lockers.png',
            label: 'LOCKERS',
            interactLabel: 'Check the lockers',
            message: 'Rows of dented lockers.',
          ),
          InteriorProp(
            x: 1400,
            y: 280,
            w: 110,
            h: 170,
            color: 0xFF8E7CC3,
            art: 'school_library.png',
            label: 'LIBRARY',
            interactLabel: 'Browse the shelf',
            message: 'Textbooks older than you are.',
          ),
          InteriorProp(
            x: 690,
            y: 164,
            w: 130,
            h: 98,
            color: 0xFFC79A6B,
            art: 'school_notice_board.png',
            label: 'NOTICES',
            interactLabel: 'Read the class notices',
          ),
          InteriorProp(
            x: 1050,
            y: 300,
            w: 190,
            h: 108,
            color: 0xFF6D8DB5,
            art: 'town_sofa.png',
            label: 'LIBRARY SOFA',
            interactLabel: 'Sit on the library sofa',
            townRelax: 'school',
          ),
          InteriorProp(
            x: 556,
            y: 178,
            w: 76,
            h: 100,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1000,
            y: 720,
            w: 68,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(x: 330, width: 240, curtains: false),
          InteriorWindow(x: 1040, width: 220, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 1005,
            y: 288,
            w: 280,
            h: 155,
            color: 0xFFB89A6A,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 350, y: 300, w: 220, h: 120),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1180,
            y: 360,
            w: 240,
            h: 130,
            color: 0x33FFE6A8,
          ),
        ],
      );

    case 'plaza':
      return const InteriorLayout(
        id: 'plaza',
        title: 'Plaza',
        floorColor: 0xFFD9D9D9,
        wallColor: 0xFF93C47D,
        trimColor: 0xFF93C47D,
        floorStyle: FloorStyle.pavers,
        entryMessage: 'The plaza is busy with students and vendors.',
        exitMessage: 'You leave the plaza.',
        // Stone-paved square: fountain in the middle, vendor stall and
        // benches around it, and a clear paved way from the door to the
        // fountain with a cross path between the stalls and benches.
        paths: [
          InteriorPath(
            x: 665,
            y: 630,
            w: 270,
            h: 320,
            color: 0xFFE9E1CF,
            borderColor: 0xFFB5AA92,
            style: PathStyle.paver,
          ),
          InteriorPath(
            x: 80,
            y: 660,
            w: 1440,
            h: 130,
            color: 0xFFE9E1CF,
            borderColor: 0xFFB5AA92,
            style: PathStyle.paver,
          ),
        ],
        npcs: [
          InteriorNpc(
            name: 'Nena',
            x: 540,
            y: 815,
            facing: -1,
            shirt: 0xFFE06666,
            message: 'Fresh fruit! Sweet and cheap today.',
          ),
          InteriorNpc(
            name: 'Lito',
            x: 250,
            y: 708,
            walkToX: 1360,
            walkToY: 708,
            shirt: 0xFF6D9EEB,
            message: 'Nice day to sit by the fountain.',
          ),
          InteriorNpc(
            name: 'Mila',
            x: 1045,
            y: 372,
            shirt: 0xFFC27BA0,
            message: 'I always sit near this bench after class.',
          ),
        ],
        props: [
          InteriorProp(
            x: 692,
            y: 390,
            w: 216,
            h: 180,
            color: 0xFF6FA8DC,
            art: 'plaza_fountain.png',
            label: 'FOUNTAIN',
            interactLabel: 'Look in the fountain',
            message: 'Coins glitter at the bottom.',
          ),
          InteriorProp(
            x: 195,
            y: 223,
            w: 170,
            h: 85,
            color: 0xFFE06666,
            art: 'plaza_vendor.png',
            label: 'VENDOR',
            interactLabel: 'Step into the plaza',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 1195,
            y: 328,
            w: 150,
            h: 55,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Search the bench',
            message: 'Maria said she sat near a bench like this.',
            townRelax: 'plaza',
          ),
          InteriorProp(
            x: 1195,
            y: 548,
            w: 150,
            h: 55,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Search the bench',
            message: 'Just crumbs and an old newspaper.',
          ),
          InteriorProp(
            x: 250,
            y: 800,
            w: 160,
            h: 85,
            color: 0xFFFFD966,
            art: 'plaza_stall.png',
            label: 'STALL',
            interactLabel: 'Browse the stall',
            message: 'Fresh fruit, cheap and sweet.',
          ),
          InteriorProp(
            x: 430,
            y: 220,
            w: 140,
            h: 112,
            color: 0xFFC79A6B,
            art: 'plaza_lost_found.png',
            label: 'LOST & FOUND',
            interactLabel: 'Check the lost and found',
          ),
          InteriorProp(
            x: 1030,
            y: 790,
            w: 170,
            h: 62,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Sit on the bench',
            townRelax: 'plaza',
          ),
          InteriorProp(
            x: 1470,
            y: 260,
            w: 80,
            h: 110,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1380,
            y: 790,
            w: 96,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 1000,
            y: 765,
            w: 230,
            h: 105,
            color: 0xFFCFA872,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 620, y: 360, w: 250, h: 160),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1230,
            y: 460,
            w: 220,
            h: 130,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 180,
            y: 650,
            w: 240,
            h: 130,
            color: 0x33FFE6A8,
          ),
        ],
      );

    case 'church':
      return const InteriorLayout(
        id: 'church',
        title: 'Church',
        floorColor: 0xFFE0E0E0,
        wallColor: 0xFFD9D2E9,
        trimColor: 0xFF8E7CC3,
        floorStyle: FloorStyle.checker,
        floorAccent: 0xFFC9C4D8,
        entryMessage: 'Stained light falls across the pews.',
        exitMessage: 'You step back outside.',
        // Nave layout: a wide central nave with the altar at the top, twelve
        // pews in four columns around the red centre runner, and a side chapel
        // (left) and choir room (right) reached through the side walls.
        roomLabels: [
          InteriorRoomLabel(text: 'NAVE', x: 600, y: 160, w: 400, h: 34),
          InteriorRoomLabel(text: 'CHAPEL', x: 42, y: 164, w: 220, h: 34),
          InteriorRoomLabel(text: 'CHOIR ROOM', x: 1330, y: 164, w: 236, h: 34),
        ],
        walls: [
          InteriorWall(x: 280, y: 150, w: 20, h: 330),
          InteriorWall(x: 280, y: 590, w: 20, h: 386),
          InteriorWall(x: 1300, y: 150, w: 20, h: 330),
          InteriorWall(x: 1300, y: 590, w: 20, h: 386),
        ],
        paths: [
          InteriorPath(
            x: 300,
            y: 150,
            w: 1000,
            h: 826,
            color: 0x66F0E8D0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 256,
            h: 826,
            color: 0x66DCD3F0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1320,
            y: 150,
            w: 256,
            h: 826,
            color: 0x66F5E7C0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 280,
            y: 480,
            w: 20,
            h: 110,
            color: 0x80F0E8D0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1300,
            y: 480,
            w: 20,
            h: 110,
            color: 0x80F0E8D0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 725,
            y: 320,
            w: 150,
            h: 630,
            color: 0xFFB03A2E,
            borderColor: 0xFFE5C07B,
            style: PathStyle.carpet,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Sister Ana',
            x: 225,
            y: 410,
            facing: -1,
            shirt: 0xFF8E7CC3,
            hair: 0xFF2E2A27,
            message: 'Light a candle if you need a quiet minute.',
          ),
          InteriorNpc(
            name: 'Lola Pacing',
            x: 1272,
            y: 760,
            walkToX: 1272,
            walkToY: 320,
            facing: -1,
            shirt: 0xFF76A5AF,
            message: 'I walk the side aisle every morning.',
          ),
          InteriorNpc(
            name: 'Kiko',
            x: 1448,
            y: 450,
            facing: 1,
            shirt: 0xFFF6B26B,
            message: 'The choir practices here on Sundays.',
          ),
        ],
        props: [
          InteriorProp(
            x: 690,
            y: 209,
            w: 220,
            h: 72,
            color: 0xFFF1F1F1,
            art: 'church_altar.png',
            label: 'ALTAR',
            interactLabel: 'Step into the church',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 95,
            y: 300,
            w: 90,
            h: 85,
            color: 0xFFFFD966,
            art: 'church_candles.png',
            label: 'CANDLES',
            interactLabel: 'Light a candle',
            message: 'Warm candlelight. It feels calmer here.',
          ),
          InteriorProp(
            x: 352,
            y: 470,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'You bow your head for a moment.',
          ),
          InteriorProp(
            x: 522,
            y: 470,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'You bow your head for a moment.',
          ),
          InteriorProp(
            x: 928,
            y: 470,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'You bow your head for a moment.',
          ),
          InteriorProp(
            x: 1098,
            y: 470,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'You bow your head for a moment.',
          ),
          InteriorProp(
            x: 352,
            y: 610,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'The wood creaks under you.',
          ),
          InteriorProp(
            x: 522,
            y: 610,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'The wood creaks under you.',
          ),
          InteriorProp(
            x: 928,
            y: 610,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'The wood creaks under you.',
          ),
          InteriorProp(
            x: 1098,
            y: 610,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'The wood creaks under you.',
          ),
          InteriorProp(
            x: 352,
            y: 750,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'Near the back, close to the door.',
          ),
          InteriorProp(
            x: 522,
            y: 750,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'Near the back, close to the door.',
          ),
          InteriorProp(
            x: 928,
            y: 750,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'Near the back, close to the door.',
          ),
          InteriorProp(
            x: 1098,
            y: 750,
            w: 150,
            h: 72,
            color: 0xFFB45F06,
            art: 'church_pew.png',
            label: 'PEW',
            interactLabel: 'Sit in the pew',
            message: 'Near the back, close to the door.',
          ),
          InteriorProp(
            x: 1352,
            y: 240,
            w: 136,
            h: 156,
            color: 0xFFC79A6B,
            art: 'church_notice_board.png',
            label: 'BULLETIN',
            interactLabel: 'Read the parish bulletin',
          ),
          InteriorProp(
            x: 52,
            y: 180,
            w: 190,
            h: 108,
            color: 0xFF8B5A2B,
            art: 'town_sofa.png',
            label: 'PRAYER SOFA',
            interactLabel: 'Sit on the prayer sofa',
            townRelax: 'church',
          ),
          InteriorProp(
            x: 1340,
            y: 650,
            w: 84,
            h: 112,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1360,
            y: 800,
            w: 68,
            h: 100,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(
            x: 320,
            width: 180,
            height: 130,
            y: 12,
            curtains: false,
          ),
          InteriorWindow(
            x: 708,
            width: 200,
            height: 130,
            y: 12,
            curtains: false,
          ),
          InteriorWindow(
            x: 1060,
            width: 180,
            height: 130,
            y: 12,
            curtains: false,
          ),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 34,
            y: 166,
            w: 232,
            h: 160,
            color: 0xFF9C4A3A,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 630, y: 250, w: 280, h: 160),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 520,
            y: 640,
            w: 620,
            h: 150,
            color: 0x33FFE6A8,
          ),
        ],
      );

    case 'park':
      return const InteriorLayout(
        id: 'park',
        title: 'Park',
        floorColor: 0xFF9CCC65,
        wallColor: 0xFF38761D,
        trimColor: 0xFF6AA84F,
        floorStyle: FloorStyle.grass,
        entryMessage: 'Birdsong, cut grass, a faint smell of sweat.',
        exitMessage: 'You walk back to the street.',
        // Park layout: gym and trees along the back, pond in the lower
        // right, bench under the left trees, and a stone path from the
        // door that branches across the lawn.
        paths: [
          InteriorPath(
            x: 695,
            y: 430,
            w: 210,
            h: 520,
            color: 0xFFD8C4A0,
            borderColor: 0xFF9C8763,
            style: PathStyle.paver,
          ),
          InteriorPath(
            x: 330,
            y: 450,
            w: 1150,
            h: 120,
            color: 0xFFD8C4A0,
            borderColor: 0xFF9C8763,
            style: PathStyle.paver,
          ),
        ],
        npcs: [
          InteriorNpc(
            name: 'Rico',
            x: 380,
            y: 505,
            walkToX: 1400,
            walkToY: 505,
            speed: 68,
            shirt: 0xFFE06666,
            message: 'Two more laps, then a rest.',
          ),
          InteriorNpc(
            name: 'Mang Toto',
            x: 880,
            y: 760,
            shirt: 0xFF93C47D,
            message: 'The ducks are friendly. The fish are not.',
          ),
          InteriorNpc(
            name: 'Ate Bea',
            x: 630,
            y: 760,
            facing: -1,
            shirt: 0xFFC27BA0,
            message: 'Ben trains near this bench. He is hard to miss.',
          ),
        ],
        props: [
          InteriorProp(
            x: 196,
            y: 242,
            w: 168,
            h: 126,
            color: 0xFF666666,
            art: 'park_gym.png',
            label: 'GYM',
            interactLabel: 'Step into the park',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 1000,
            y: 671,
            w: 360,
            h: 188,
            color: 0xFF4A86E8,
            art: 'park_pond.png',
            label: 'POND',
            interactLabel: 'Watch the pond',
            message: 'Ducks paddle past without a care.',
          ),
          InteriorProp(
            x: 776,
            y: 196,
            w: 187,
            h: 187,
            color: 0xFF2E7D32,
            art: 'park_tree.png',
            label: 'TREE',
            interactLabel: 'Rest under the tree',
            message: 'Shade, and a breeze through the leaves.',
          ),
          InteriorProp(
            x: 1255,
            y: 215,
            w: 170,
            h: 170,
            color: 0xFF2E7D32,
            art: 'park_tree.png',
            label: 'TREE',
            interactLabel: 'Look at the tree',
            message: 'Some initials carved into the bark.',
          ),
          InteriorProp(
            x: 355,
            y: 728,
            w: 150,
            h: 55,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Sit on the bench',
            message: 'Ben sometimes trains right here.',
          ),
          InteriorProp(
            x: 480,
            y: 210,
            w: 140,
            h: 130,
            color: 0xFFC79A6B,
            art: 'park_notice_board.png',
            label: 'EVENTS',
            interactLabel: 'Read the park events board',
          ),
          InteriorProp(
            x: 1000,
            y: 430,
            w: 170,
            h: 62,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Sit on the bench',
            townRelax: 'park',
          ),
          InteriorProp(
            x: 1400,
            y: 690,
            w: 94,
            h: 116,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
          InteriorProp(
            x: 80,
            y: 250,
            w: 84,
            h: 112,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
        ],
        floorMarks: [
          InteriorFloorMark(FloorMarkKind.lamp, x: 300, y: 690, w: 280, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 960,
            y: 630,
            w: 420,
            h: 160,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 460, y: 200, w: 220, h: 140),
        ],
      );

    case 'workplace':
      return const InteriorLayout(
        id: 'workplace',
        title: 'Café',
        floorColor: 0xFFE8D5B7,
        wallColor: 0xFFFFD966,
        trimColor: 0xFFB45F06,
        floorStyle: FloorStyle.checker,
        floorAccent: 0xFFD7B48C,
        entryMessage: 'The café smells of coffee and warm bread.',
        exitMessage: 'You push the café door open and leave.',
        // Café layout: a central order hall with the espresso bar and counter
        // at the back, a cosy corner room with one table on the left, and a
        // window room with two tables on the right.
        roomLabels: [
          InteriorRoomLabel(text: 'ORDER HERE', x: 610, y: 158, w: 380, h: 34),
          InteriorRoomLabel(text: 'COZY CORNER', x: 82, y: 162, w: 400, h: 34),
          InteriorRoomLabel(
            text: 'WINDOW ROOM',
            x: 1098,
            y: 162,
            w: 440,
            h: 34,
          ),
        ],
        walls: [
          InteriorWall(x: 540, y: 150, w: 20, h: 510),
          InteriorWall(x: 540, y: 770, w: 20, h: 206),
          InteriorWall(x: 1040, y: 150, w: 20, h: 510),
          InteriorWall(x: 1040, y: 770, w: 20, h: 206),
        ],
        paths: [
          InteriorPath(
            x: 560,
            y: 150,
            w: 480,
            h: 826,
            color: 0x66F3E4CB,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 516,
            h: 826,
            color: 0x66E8F1DC,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 150,
            w: 516,
            h: 826,
            color: 0x66F7E3D4,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 540,
            y: 660,
            w: 20,
            h: 110,
            color: 0x80F3E4CB,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1040,
            y: 660,
            w: 20,
            h: 110,
            color: 0x80F3E4CB,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Ate Joy',
            x: 980,
            y: 410,
            facing: -1,
            shirt: 0xFF8E7CC3,
            message: 'One flat white coming right up.',
          ),
          InteriorNpc(
            name: 'Nica',
            x: 400,
            y: 600,
            facing: -1,
            shirt: 0xFFE06666,
            message: 'The corner table has the best light.',
          ),
          InteriorNpc(
            name: 'Sam',
            x: 1140,
            y: 760,
            facing: 1,
            walkToX: 1480,
            walkToY: 760,
            shirt: 0xFF6D9EEB,
            message: 'I come here for the smell of fresh bread.',
          ),
        ],
        props: [
          InteriorProp(
            x: 740,
            y: 200,
            w: 120,
            h: 45,
            color: 0xFF999999,
            art: 'cafe_espresso.png',
            label: 'ESPRESSO',
            interactLabel: 'Check the machine',
            message: 'Steam hisses from the group head.',
          ),
          InteriorProp(
            x: 660,
            y: 280,
            w: 280,
            h: 72,
            color: 0xFFB45F06,
            art: 'cafe_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step into the café',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 230,
            y: 500,
            w: 104,
            h: 84,
            color: 0xFFC79A6B,
            art: 'cafe_table.png',
            label: 'TABLE',
            interactLabel: 'Wipe the table',
            message: 'Crumbs, and a tip left behind.',
          ),
          InteriorProp(
            x: 1159,
            y: 460,
            w: 104,
            h: 84,
            color: 0xFFC79A6B,
            art: 'cafe_table.png',
            label: 'TABLE',
            interactLabel: 'Wipe the table',
            message: 'A couple of regulars sit here.',
          ),
          InteriorProp(
            x: 1373,
            y: 460,
            w: 104,
            h: 84,
            color: 0xFFC79A6B,
            art: 'cafe_table.png',
            label: 'TABLE',
            interactLabel: 'Wipe the table',
            message: 'The window table. Best light in the shop.',
          ),
          InteriorProp(
            x: 60,
            y: 240,
            w: 144,
            h: 154,
            color: 0xFF9C6A38,
            art: 'cafe_special_board.png',
            label: 'SPECIALS',
            interactLabel: 'Read today’s specials',
          ),
          InteriorProp(
            x: 60,
            y: 640,
            w: 190,
            h: 110,
            color: 0xFF9C6A38,
            art: 'town_sofa.png',
            label: 'COZY SOFA',
            interactLabel: 'Sit on the cozy sofa',
            townRelax: 'workplace',
          ),
          InteriorProp(
            x: 430,
            y: 200,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1180,
            y: 680,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
          InteriorProp(
            x: 1370,
            y: 680,
            w: 104,
            h: 84,
            color: 0xFFC79A6B,
            art: 'cafe_table.png',
            label: 'TABLE',
            interactLabel: 'Wipe the table',
            message: 'A quiet table near the window.',
          ),
        ],
        windows: [
          InteriorWindow(x: 120, width: 200, curtains: true),
          InteriorWindow(x: 1120, width: 180, curtains: true),
          InteriorWindow(x: 1340, width: 170, curtains: true),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 190,
            y: 470,
            w: 190,
            h: 170,
            color: 0xFFB5805A,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 300, y: 500, w: 260, h: 150),
          InteriorFloorMark(FloorMarkKind.lamp, x: 740, y: 280, w: 300, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1280,
            y: 470,
            w: 300,
            h: 150,
            color: 0x33FFE6A8,
          ),
        ],
      );
    case 'bank':
      return const InteriorLayout(
        id: 'bank',
        title: 'Bank',
        floorColor: 0xFFE8E4DA,
        wallColor: 0xFFB7C9E2,
        trimColor: 0xFF5B7FA6,
        floorStyle: FloorStyle.marble,
        entryMessage:
            'Cool air and polished marble. A queue rope snakes ahead.',
        exitMessage: 'You step back outside.',
        // Bank floor plan: a wide marble lobby along the front, the tellers'
        // hall in the middle at the back, a locked vault room on the left and
        // an indoor ATM room on the right.
        roomLabels: [
          InteriorRoomLabel(text: 'VAULT', x: 102, y: 164, w: 300, h: 34),
          InteriorRoomLabel(text: 'TELLERS', x: 640, y: 164, w: 320, h: 34),
          InteriorRoomLabel(text: 'ATM', x: 1268, y: 164, w: 160, h: 34),
          InteriorRoomLabel(text: 'LOBBY', x: 650, y: 820, w: 300, h: 34),
        ],
        walls: [
          InteriorWall(x: 24, y: 560, w: 186, h: 20),
          InteriorWall(x: 320, y: 560, w: 300, h: 20),
          InteriorWall(x: 980, y: 560, w: 310, h: 20),
          InteriorWall(x: 1400, y: 560, w: 176, h: 20),
          InteriorWall(x: 480, y: 150, w: 20, h: 410),
          InteriorWall(x: 1100, y: 150, w: 20, h: 410),
        ],
        paths: [
          InteriorPath(
            x: 24,
            y: 580,
            w: 1552,
            h: 396,
            color: 0x66DCE6F0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 456,
            h: 410,
            color: 0x66D9D9E2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 500,
            y: 150,
            w: 600,
            h: 410,
            color: 0x66CFE0F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1120,
            y: 150,
            w: 456,
            h: 410,
            color: 0x66D6EEE6,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 210,
            y: 560,
            w: 110,
            h: 20,
            color: 0x80DCE6F0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 620,
            y: 560,
            w: 360,
            h: 20,
            color: 0x80DCE6F0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1290,
            y: 560,
            w: 110,
            h: 20,
            color: 0x80DCE6F0,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Grace',
            x: 540,
            y: 720,
            facing: 1,
            shirt: 0xFF76A5AF,
            message: 'Take a number. The queue is moving. Slowly.',
          ),
          InteriorNpc(
            name: 'Pol',
            x: 220,
            y: 850,
            facing: 1,
            walkToX: 1380,
            walkToY: 850,
            shirt: 0xFF5B6E8C,
            message: 'I have been in line since lunch.',
          ),
          InteriorNpc(
            name: 'Rose',
            x: 1210,
            y: 440,
            facing: 1,
            shirt: 0xFFF6B26B,
            message: 'The indoor ATM is faster than the queue.',
          ),
        ],
        props: [
          InteriorProp(
            x: 690,
            y: 240,
            w: 220,
            h: 94,
            color: 0xFF5B7FA6,
            art: 'bank_teller.png',
            label: 'TELLER',
            interactLabel: 'Step into the bank',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 197,
            y: 300,
            w: 110,
            h: 100,
            color: 0xFF8E8E8E,
            art: 'bank_vault.png',
            label: 'VAULT',
            interactLabel: 'Look at the vault',
            message: 'A massive steel door. Best not to touch it.',
          ),
          InteriorProp(
            x: 1293,
            y: 280,
            w: 110,
            h: 130,
            color: 0xFF2E7D5B,
            art: 'bank_atm.png',
            label: 'ATM',
            interactLabel: 'Use the indoor ATM',
            atm: true,
          ),
          InteriorProp(
            x: 632,
            y: 660,
            w: 336,
            h: 38,
            color: 0xFFB45F06,
            art: 'bank_queue.png',
            label: 'QUEUE',
            interactLabel: 'Wait in line',
            message: 'The line barely moves. Classic.',
          ),
          InteriorProp(
            x: 70,
            y: 700,
            w: 144,
            h: 150,
            color: 0xFFC79A6B,
            art: 'bank_rates_board.png',
            label: 'RATES BOARD',
            interactLabel: 'Read the bank notice board',
          ),
          InteriorProp(
            x: 1150,
            y: 700,
            w: 190,
            h: 110,
            color: 0xFF5B6E8C,
            art: 'town_sofa.png',
            label: 'WAITING SOFA',
            interactLabel: 'Sit on the waiting sofa',
            townRelax: 'bank',
          ),
          InteriorProp(
            x: 1380,
            y: 690,
            w: 84,
            h: 112,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 300,
            y: 690,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(x: 180, width: 160, curtains: false),
          InteriorWindow(x: 660, width: 200, curtains: false),
          InteriorWindow(x: 1240, width: 180, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 1120,
            y: 670,
            w: 360,
            h: 170,
            color: 0xFF8B98B0,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 720, y: 300, w: 260, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1370,
            y: 470,
            w: 220,
            h: 120,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 200, y: 470, w: 240, h: 130),
        ],
      );

    case 'mall':
      return const InteriorLayout(
        id: 'mall',
        title: 'Mall',
        floorColor: 0xFFF1E8D8,
        wallColor: 0xFFD5A6BD,
        trimColor: 0xFF8E7CC3,
        floorStyle: FloorStyle.tile,
        entryMessage: 'Music, chatter, and the smell of fried snacks.',
        exitMessage: 'You head back to the street.',
        // Mall layout: a central concourse from the door with two shops on
        // each side: gadgets and fashion to the left, the food court and a
        // seating area to the right.
        roomLabels: [
          InteriorRoomLabel(text: 'CONCOURSE', x: 600, y: 160, w: 400, h: 34),
          InteriorRoomLabel(text: 'GADGETS', x: 92, y: 164, w: 380, h: 34),
          InteriorRoomLabel(text: 'FOOD COURT', x: 1098, y: 164, w: 440, h: 34),
          InteriorRoomLabel(text: 'FASHION', x: 92, y: 594, w: 380, h: 34),
          InteriorRoomLabel(text: 'SEATING', x: 1108, y: 594, w: 420, h: 34),
        ],
        walls: [
          InteriorWall(x: 540, y: 150, w: 20, h: 160),
          InteriorWall(x: 540, y: 420, w: 20, h: 290),
          InteriorWall(x: 540, y: 820, w: 20, h: 156),
          InteriorWall(x: 1040, y: 150, w: 20, h: 160),
          InteriorWall(x: 1040, y: 420, w: 20, h: 290),
          InteriorWall(x: 1040, y: 820, w: 20, h: 156),
          InteriorWall(x: 24, y: 560, w: 516, h: 20),
          InteriorWall(x: 1060, y: 560, w: 516, h: 20),
        ],
        paths: [
          InteriorPath(
            x: 560,
            y: 150,
            w: 480,
            h: 826,
            color: 0x66F0E4D2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 516,
            h: 410,
            color: 0x66DCE9F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 150,
            w: 516,
            h: 410,
            color: 0x66FBE4C8,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 580,
            w: 516,
            h: 396,
            color: 0x66F7DCE4,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 580,
            w: 516,
            h: 396,
            color: 0x66DDF0DF,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 540,
            y: 310,
            w: 20,
            h: 110,
            color: 0x80F0E4D2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 540,
            y: 710,
            w: 20,
            h: 110,
            color: 0x80F0E4D2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1040,
            y: 310,
            w: 20,
            h: 110,
            color: 0x80F0E4D2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1040,
            y: 710,
            w: 20,
            h: 110,
            color: 0x80F0E4D2,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Guard Tino',
            x: 980,
            y: 850,
            facing: -1,
            shirt: 0xFF4A5568,
            message: 'No loitering in the corridor... unless you shop.',
          ),
          InteriorNpc(
            name: 'Bea',
            x: 610,
            y: 620,
            facing: 1,
            walkToX: 990,
            walkToY: 620,
            shirt: 0xFFC27BA0,
            message: 'I am just looking, I promise.',
          ),
          InteriorNpc(
            name: 'Kuya Tan',
            x: 430,
            y: 460,
            facing: -1,
            shirt: 0xFF6D9EEB,
            message: 'That new console is out of my budget.',
          ),
          InteriorNpc(
            name: 'Ate Cess',
            x: 430,
            y: 850,
            facing: -1,
            shirt: 0xFFF6B26B,
            message: 'The sale rack is over there.',
          ),
        ],
        props: [
          InteriorProp(
            x: 1228,
            y: 260,
            w: 180,
            h: 110,
            color: 0xFFE69138,
            art: 'mall_foodcourt.png',
            label: 'FOOD CRT',
            interactLabel: 'Step into the mall',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 207,
            y: 270,
            w: 150,
            h: 110,
            color: 0xFF6FA8DC,
            art: 'mall_gadgets.png',
            label: 'GADGETS',
            interactLabel: 'Browse gadgets',
            message: 'Phones and consoles behind glass. Out of budget.',
          ),
          InteriorProp(
            x: 207,
            y: 710,
            w: 150,
            h: 110,
            color: 0xFFE06666,
            art: 'mall_fashion.png',
            label: 'FASHION',
            interactLabel: 'Browse clothes',
            message: 'Uniforms are not in fashion this season.',
          ),
          InteriorProp(
            x: 1158,
            y: 700,
            w: 320,
            h: 100,
            color: 0xFFC79A6B,
            art: 'mall_bench.png',
            label: 'BENCH',
            interactLabel: 'Sit on the bench',
            message: 'Shoppers stream past in both directions.',
            townRelax: 'mall',
          ),
          InteriorProp(
            x: 60,
            y: 300,
            w: 140,
            h: 150,
            color: 0xFFE69138,
            art: 'mall_promo_board.png',
            label: 'PROMO BOARD',
            interactLabel: 'Read the mall promo board',
          ),
          InteriorProp(
            x: 420,
            y: 720,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 70,
            y: 740,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
          InteriorProp(
            x: 430,
            y: 270,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(x: 620, width: 220, curtains: false),
          InteriorWindow(x: 860, width: 130, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 1090,
            y: 690,
            w: 460,
            h: 160,
            color: 0xFFCFA872,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 720, y: 330, w: 240, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1280,
            y: 360,
            w: 280,
            h: 150,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 240, y: 360, w: 260, h: 140),
          InteriorFloorMark(FloorMarkKind.lamp, x: 240, y: 780, w: 260, h: 140),
        ],
      );
    case 'repair':
      // The loose 12mm wrench turns up in a different corner each day.
      const wrenchSpots = [
        [500.0, 420.0], // Workshop, below the chalkboard
        [1000.0, 450.0], // Parts Room, right corner
        [1260.0, 430.0], // Bike Bay, by the bell wall and pump
        [150.0, 820.0], // Service Hall, below the waiting chairs
      ];
      final wrench = wrenchSpots[(day - 1) % wrenchSpots.length];
      return InteriorLayout(
        id: 'repair',
        title: 'Repair Shop',
        floorColor: 0xFFCFCFCF,
        wallColor: 0xFF8E9E9E,
        trimColor: 0xFF5B5B5B,
        floorStyle: FloorStyle.concrete,
        entryMessage: 'Oil, rubber, and the clang of tools.',
        exitMessage: 'You step back outside.',
        // A high window on the back wall brings daylight into the bays.
        windows: [
          InteriorWindow(
            x: 640,
            width: 320,
            height: 100,
            y: 24,
            curtains: false,
          ),
        ],
        // Garage layout: a wide service hall behind the entrance, with three
        // work rooms along the back wall: the workshop, the parts room and the
        // bike bay.
        roomLabels: [
          InteriorRoomLabel(text: 'WORKSHOP', x: 132, y: 164, w: 460, h: 34),
          InteriorRoomLabel(text: 'PARTS ROOM', x: 740, y: 164, w: 340, h: 34),
          InteriorRoomLabel(text: 'BIKE BAY', x: 1160, y: 164, w: 376, h: 34),
          InteriorRoomLabel(
            text: 'SERVICE HALL',
            x: 700,
            y: 630,
            w: 420,
            h: 34,
          ),
          // Stencilled shop rule by the workshop floor.
          InteriorRoomLabel(
            text: 'NO LOOSE BOLTS ON THE FLOOR',
            x: 400,
            y: 505,
            w: 280,
            h: 18,
            color: 0x99FFE08A,
          ),
        ],
        // Floor details: oil spots, tire marks, painted bays, hazard tape at
        // the doorways, a customer line by the counter, and two warm hanging
        // lamp pools over the workbench and bike bay.
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.oilStain,
            x: 430,
            y: 350,
            w: 100,
            h: 55,
            color: 0xFF241A12,
          ),
          InteriorFloorMark(
            FloorMarkKind.oilStain,
            x: 930,
            y: 450,
            w: 80,
            h: 45,
            color: 0xFF241A12,
          ),
          InteriorFloorMark(
            FloorMarkKind.oilStain,
            x: 1320,
            y: 415,
            w: 100,
            h: 55,
            color: 0xFF241A12,
          ),
          InteriorFloorMark(
            FloorMarkKind.tireTrack,
            x: 1350,
            y: 420,
            w: 110,
            h: 150,
            color: 0xFF222222,
          ),
          InteriorFloorMark(
            FloorMarkKind.bayOutline,
            x: 60,
            y: 172,
            w: 628,
            h: 392,
          ),
          InteriorFloorMark(
            FloorMarkKind.bayOutline,
            x: 1132,
            y: 172,
            w: 432,
            h: 392,
          ),
          InteriorFloorMark(
            FloorMarkKind.hazardTape,
            x: 680,
            y: 908,
            w: 240,
            h: 16,
          ),
          InteriorFloorMark(
            FloorMarkKind.hazardTape,
            x: 280,
            y: 582,
            w: 110,
            h: 16,
          ),
          InteriorFloorMark(
            FloorMarkKind.hazardTape,
            x: 860,
            y: 582,
            w: 110,
            h: 16,
          ),
          InteriorFloorMark(
            FloorMarkKind.hazardTape,
            x: 1290,
            y: 582,
            w: 160,
            h: 16,
          ),
          InteriorFloorMark(
            FloorMarkKind.safetyLine,
            x: 1040,
            y: 800,
            w: 220,
            h: 8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 225,
            y: 310,
            w: 340,
            h: 280,
            color: 0xFFFFD98A,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1173,
            y: 320,
            w: 350,
            h: 300,
            color: 0xFFFFD98A,
          ),
        ],
        walls: [
          InteriorWall(x: 24, y: 580, w: 256, h: 20),
          InteriorWall(x: 390, y: 580, w: 470, h: 20),
          InteriorWall(x: 970, y: 580, w: 320, h: 20),
          InteriorWall(x: 1450, y: 580, w: 126, h: 20),
          InteriorWall(x: 700, y: 150, w: 20, h: 430),
          InteriorWall(x: 1100, y: 150, w: 20, h: 430),
        ],
        paths: [
          InteriorPath(
            x: 24,
            y: 600,
            w: 1552,
            h: 376,
            color: 0x66E2E2E2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 676,
            h: 430,
            color: 0x66D9DDE0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 720,
            y: 150,
            w: 380,
            h: 430,
            color: 0x66DCE6E8,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1120,
            y: 150,
            w: 456,
            h: 430,
            color: 0x66E6DED2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 280,
            y: 580,
            w: 110,
            h: 20,
            color: 0x80E2E2E2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 860,
            y: 580,
            w: 110,
            h: 20,
            color: 0x80E2E2E2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1290,
            y: 580,
            w: 160,
            h: 20,
            color: 0x80E2E2E2,
            style: PathStyle.zone,
          ),
        ],

        // People move like a real crew: Tino carries tools between the
        // workbench and the bike bay, Jun works the bike stand then checks the
        // parts shelves, and Boss Rudy patrols the hall and stops at the
        // counter. Each one has a few rotating lines.
        npcs: [
          InteriorNpc(
            name: 'Mekaniko Tino',
            x: 350,
            y: 420,
            facing: -1,
            shirt: 0xFF76A5AF,
            speed: 48,
            message: 'Hand me the 12mm wrench, would you?',
            extraLines: [
              'Careful with that stand. It bites.',
              'A clean bench is a safe bench.',
              'Mind the oil. It marks shoes.',
            ],
            route: [
              InteriorNpcWaypoint(350, 420, pause: 2.2),
              InteriorNpcWaypoint(335, 850),
              InteriorNpcWaypoint(1320, 850),
              InteriorNpcWaypoint(1320, 640),
              InteriorNpcWaypoint(1375, 640),
              InteriorNpcWaypoint(1330, 460, pause: 2.4),
            ],
          ),
          InteriorNpc(
            name: 'Jun',
            x: 1330,
            y: 450,
            facing: 1,
            shirt: 0xFF93C47D,
            speed: 48,
            message: 'This bike needs a new chain.',
            extraLines: [
              'See something loose? Tighten it before it squeaks.',
              'The parts shelves are labelled. Mostly.',
              'A tire patch done right lasts a year.',
            ],
            route: [
              InteriorNpcWaypoint(1330, 450, pause: 3.0),
              InteriorNpcWaypoint(1375, 560),
              InteriorNpcWaypoint(1375, 640),
              InteriorNpcWaypoint(1320, 640),
              InteriorNpcWaypoint(1320, 850),
              InteriorNpcWaypoint(915, 850),
              InteriorNpcWaypoint(915, 640),
              InteriorNpcWaypoint(915, 560),
              InteriorNpcWaypoint(915, 430, pause: 2.5),
            ],
          ),
          InteriorNpc(
            name: 'Boss Rudy',
            x: 310,
            y: 810,
            facing: 1,
            shirt: 0xFFF6B26B,
            speed: 46,
            message: 'Tell me if you find a loose bolt.',
            extraLines: [
              'Keys stay on the hook. Wrenches stay on the bench.',
              'If the radio gets too loud, tell me. Then tell me again.',
              'Customers first. Then the bikes. Then lunch.',
            ],
            route: [
              InteriorNpcWaypoint(310, 810, pause: 2.0),
              InteriorNpcWaypoint(620, 860),
              InteriorNpcWaypoint(960, 860),
              InteriorNpcWaypoint(1130, 840, pause: 2.5),
            ],
          ),
        ],
        props: [
          // Service counter: the shop's main menu point by the entrance.
          InteriorProp(
            x: 1040,
            y: 665,
            w: 220,
            h: 120,
            color: 0xFF8A5A34,
            art: 'repair_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step up to the service counter',
            opensMenu: true,
            venueScene: true,
          ),
          // Waiting area in the service hall.
          InteriorProp(
            x: 110,
            y: 670,
            w: 150,
            h: 100,
            color: 0xFF4A7C8C,
            art: 'repair_waiting_chairs.png',
            label: 'WAITING CHAIR',
            interactLabel: 'Sit and wait',
            sit: true,
            repairRelax: RepairRelaxArea.waitingChair,
            message: 'Plastic chairs against the wall. The cushion is cold.',
          ),
          // Creative corner: daily job board, radio, tip jar and parts phone.
          InteriorProp(
            x: 470,
            y: 632,
            w: 150,
            h: 120,
            color: 0xFF7A5538,
            art: 'repair_job_board.png',
            label: 'JOB BOARD',
            interactLabel: 'Read the job board',
          ),
          InteriorProp(
            x: 1470,
            y: 650,
            w: 90,
            h: 110,
            color: 0xFF6B4A2E,
            art: 'repair_radio.png',
            label: 'RADIO',
            interactLabel: 'Tune the radio',
          ),
          InteriorProp(
            x: 970,
            y: 700,
            w: 55,
            h: 75,
            color: 0xFFB9D6D0,
            art: 'repair_tip_jar.png',
            label: 'TIP JAR',
            interactLabel: 'Check the tip jar',
          ),
          InteriorProp(
            x: 1330,
            y: 800,
            w: 100,
            h: 110,
            color: 0xFF4A4A4A,
            art: 'repair_phone.png',
            label: 'PHONE',
            interactLabel: 'Use the parts phone',
          ),
          // Workshop: workbench has its own tasks; compressor, oil drum and
          // chalkboard dress the bay.
          InteriorProp(
            x: 262,
            y: 270,
            w: 200,
            h: 110,
            color: 0xFFB45F06,
            art: 'repair_workbench.png',
            label: 'WORKBENCH',
            interactLabel: 'Use the workbench',
            repairRelax: RepairRelaxArea.workbench,
          ),
          InteriorProp(
            x: 80,
            y: 200,
            w: 110,
            h: 150,
            color: 0xFF5A6E7A,
            art: 'repair_compressor.png',
            label: 'COMPRESSOR',
            interactLabel: 'Look at the air compressor',
            message:
                'An air compressor on wheels. The tank gauge reads full '
                'and the hose curls like a sleeping snake.',
          ),
          InteriorProp(
            x: 90,
            y: 430,
            w: 95,
            h: 125,
            color: 0xFF3A4A5A,
            art: 'repair_oil_drum.png',
            label: 'OIL DRUM',
            interactLabel: 'Check the oil drum',
            message:
                'A steel drum of motor oil. Someone has written '
                '"DO NOT OPEN" on the lid in grease pencil.',
          ),
          InteriorProp(
            x: 520,
            y: 210,
            w: 150,
            h: 130,
            color: 0xFF2F4F3F,
            art: 'repair_chalkboard.png',
            label: 'CHALKBOARD',
            interactLabel: 'Look at the chalkboard',
          ),
          // Parts room: the existing spares shelves plus a tall steel shelf.
          InteriorProp(
            x: 885,
            y: 300,
            w: 130,
            h: 90,
            color: 0xFF8E8E8E,
            art: 'repair_spares.png',
            label: 'SPARES',
            interactLabel: 'Browse spare parts',
            message: 'Shelves of chains, tires and bells.',
          ),
          InteriorProp(
            x: 745,
            y: 195,
            w: 120,
            h: 165,
            color: 0xFF7A7F84,
            art: 'repair_shelves.png',
            label: 'SHELVES',
            interactLabel: 'Browse the steel shelves',
            message:
                'Labelled bins: brake pads, cables, bells and a box of '
                'mismatched nuts and bolts.',
          ),
          // Bike bay: the bike on its stand, tire rack, pump, bell wall and
          // the shop cat on the tires. Props line the walls so the middle of
          // the bay stays open to walk in and reach each one.
          InteriorProp(
            x: 1240,
            y: 175,
            w: 96,
            h: 80,
            color: 0xFF444444,
            art: 'repair_bike.png',
            label: 'BIKE',
            interactLabel: 'Look at the bike',
            message: 'A bike waiting on a repair stand.',
          ),
          InteriorProp(
            x: 1480,
            y: 190,
            w: 90,
            h: 185,
            color: 0xFF2E2E2E,
            art: 'repair_tire_rack.png',
            label: 'TIRES',
            interactLabel: 'Look at the tire rack',
            message:
                'A rack of tires, stacked and sorted by size. The rubber '
                'smells faintly of the road.',
          ),
          InteriorProp(
            x: 1140,
            y: 445,
            w: 70,
            h: 110,
            color: 0xFFD04A3A,
            art: 'repair_pump.png',
            label: 'PUMP',
            interactLabel: 'Check the floor pump',
            message: 'A red floor pump. The gauge needle points at 40 psi.',
          ),
          InteriorProp(
            x: 1140,
            y: 300,
            w: 95,
            h: 110,
            color: 0xFFB08A3A,
            art: 'repair_bell_wall.png',
            label: 'BELL WALL',
            interactLabel: 'Look at the bell wall',
          ),
          InteriorProp(
            x: 1465,
            y: 400,
            w: 85,
            h: 85,
            color: 0xFF8A8A8A,
            art: 'repair_cat.png',
            label: 'SHOP CAT',
            interactLabel: 'See the shop cat',
          ),
          // The loose wrench moves to a new corner each day.
          InteriorProp(
            x: wrench[0],
            y: wrench[1],
            w: 58,
            h: 42,
            color: 0xFFB0B0B0,
            art: 'repair_wrench.png',
            label: 'WRENCH',
            interactLabel: 'Pick up the loose wrench',
          ),
        ],
      );

    case 'bookstore':
      // The misplaced book turns up in a different corner each day.
      const misplacedSpots = [
        [600.0, 200.0], // Manga Room, by the window
        [1015.0, 432.0], // Study Room, below the study desk
        [540.0, 540.0], // Shop Floor, by the back wall
        [1470.0, 860.0], // Shop Floor, below the counter
      ];
      final misplaced = misplacedSpots[(day - 1) % misplacedSpots.length];
      return InteriorLayout(
        id: 'bookstore',
        title: 'Book Store',
        floorColor: 0xFFEFE3C6,
        wallColor: 0xFFB45F06,
        trimColor: 0xFF7A3E00,
        floorStyle: FloorStyle.wood,
        entryMessage: 'Paper, ink, and quiet.',
        exitMessage: 'You step back outside.',
        // Two tall shop windows on the back wall bring daylight into the
        // manga room and the study room.
        windows: [
          InteriorWindow(
            x: 210,
            width: 300,
            height: 96,
            y: 26,
            curtains: false,
          ),
          InteriorWindow(
            x: 980,
            width: 300,
            height: 96,
            y: 26,
            curtains: false,
          ),
        ],
        // Book store layout: two reading rooms along the back (manga on the
        // left, study guides on the right) and a wide shop floor across the
        // front with the checkout counter by the right wall.
        roomLabels: [
          InteriorRoomLabel(text: 'MANGA ROOM', x: 102, y: 164, w: 520, h: 34),
          InteriorRoomLabel(text: 'STUDY ROOM', x: 878, y: 164, w: 540, h: 34),
          InteriorRoomLabel(text: 'SHOP FLOOR', x: 580, y: 522, w: 440, h: 34),
          // Painted floor signs for the reading nook, new arrivals and orders.
          InteriorRoomLabel(
            text: 'QUIET READING NOOK',
            x: 430,
            y: 440,
            w: 240,
            h: 16,
            color: 0x997A3E00,
          ),
          InteriorRoomLabel(
            text: 'NEW ARRIVALS',
            x: 420,
            y: 764,
            w: 230,
            h: 16,
            color: 0x997A3E00,
          ),
          InteriorRoomLabel(
            text: 'BOOK ORDERS',
            x: 1030,
            y: 742,
            w: 140,
            h: 14,
            color: 0x997A3E00,
          ),
        ],
        // Floor details: a woven rug under the reading chair, warm lamp pools
        // over the nook, display table, study corner and counter, and a
        // painted queue line in front of the checkout.
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 430,
            y: 250,
            w: 260,
            h: 220,
            color: 0xFF8A3F3F,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 350,
            y: 340,
            w: 200,
            h: 180,
            color: 0xFFFFD98A,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 435,
            y: 760,
            w: 200,
            h: 110,
            color: 0xFFFFD98A,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1197,
            y: 350,
            w: 160,
            h: 140,
            color: 0xFFFFD98A,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1330,
            y: 815,
            w: 200,
            h: 120,
            color: 0xFFFFD98A,
          ),
          InteriorFloorMark(
            FloorMarkKind.safetyLine,
            x: 1250,
            y: 820,
            w: 200,
            h: 8,
            color: 0xFFE8B05A,
          ),
        ],
        walls: [
          InteriorWall(x: 24, y: 480, w: 236, h: 20),
          InteriorWall(x: 370, y: 480, w: 690, h: 20),
          InteriorWall(x: 1170, y: 480, w: 406, h: 20),
          InteriorWall(x: 700, y: 150, w: 20, h: 330),
        ],
        paths: [
          InteriorPath(
            x: 24,
            y: 150,
            w: 676,
            h: 330,
            color: 0x66E6DDF3,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 720,
            y: 150,
            w: 856,
            h: 330,
            color: 0x66DCE8F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 500,
            w: 1552,
            h: 476,
            color: 0x66EFE0C8,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 260,
            y: 480,
            w: 110,
            h: 20,
            color: 0x80EFE0C8,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 480,
            w: 110,
            h: 20,
            color: 0x80EFE0C8,
            style: PathStyle.zone,
          ),
        ],

        // People move like a real shop team: Clerk Leni walks from the counter
        // to the manga room, Paolo browses both reading rooms, and Mia reads
        // by the manga shelf. Each one has a few rotating lines.
        npcs: [
          InteriorNpc(
            name: 'Clerk Leni',
            x: 1150,
            y: 790,
            facing: 1,
            shirt: 0xFF8E7CC3,
            speed: 46,
            message:
                'Welcome in. The reading chair is free if you want a quiet '
                'minute.',
            extraLines: [
              'The new arrivals are on the front table.',
              'Order any book at the desk. It arrives the next morning.',
              'Every event on the board earns a stamp on your club card.',
            ],
            route: [
              InteriorNpcWaypoint(1150, 790, pause: 2.4),
              InteriorNpcWaypoint(955, 880),
              InteriorNpcWaypoint(690, 885),
              InteriorNpcWaypoint(400, 870, pause: 2.0),
              InteriorNpcWaypoint(348, 870),
              InteriorNpcWaypoint(320, 430, pause: 2.6),
            ],
          ),
          InteriorNpc(
            name: 'Paolo',
            x: 200,
            y: 915,
            facing: 1,
            shirt: 0xFF6D9EEB,
            speed: 46,
            message: 'I could stay in here all afternoon.',
            extraLines: [
              'They moved the new arrivals table again. I am not complaining.',
              'The manga room has the best light in town.',
              'I heard the reading challenge board gives a prize.',
            ],
            route: [
              InteriorNpcWaypoint(200, 915, pause: 2.0),
              InteriorNpcWaypoint(520, 910),
              InteriorNpcWaypoint(820, 890),
              InteriorNpcWaypoint(980, 880),
              InteriorNpcWaypoint(980, 560),
              InteriorNpcWaypoint(1115, 560),
              InteriorNpcWaypoint(1115, 430, pause: 2.2),
              InteriorNpcWaypoint(1270, 430, pause: 2.4),
            ],
          ),
          InteriorNpc(
            name: 'Mia',
            x: 310,
            y: 430,
            facing: -1,
            shirt: 0xFFC27BA0,
            speed: 42,
            message: 'Manga is on the left wall. Start with volume one.',
            extraLines: [
              'The reading chair by the window is the best seat in the shop.',
              'Magazines are cheaper by the year. Just saying.',
              'I am on chapter forty. Do not spoil it.',
            ],
            route: [
              InteriorNpcWaypoint(310, 430, pause: 2.4),
              InteriorNpcWaypoint(175, 450, pause: 2.6),
            ],
          ),
        ],
        props: [
          // Checkout counter: the shop's main menu point by the entrance.
          InteriorProp(
            x: 1260,
            y: 700,
            w: 180,
            h: 100,
            color: 0xFF2E7D5B,
            art: 'bookstore_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step into the book store',
            opensMenu: true,
            venueScene: true,
          ),
          // Manga room: the long manga shelf, the magazine rack and the
          // reading chair by the window.
          InteriorProp(
            x: 120,
            y: 230,
            w: 110,
            h: 170,
            color: 0xFF8E7CC3,
            art: 'bookstore_manga.png',
            label: 'MANGA',
            interactLabel: 'Browse manga',
            message: 'Rows of well-thumbed volumes.',
          ),
          InteriorProp(
            x: 295,
            y: 200,
            w: 105,
            h: 165,
            color: 0xFFB45F5F,
            art: 'bookstore_magazine_rack.png',
            label: 'MAGAZINES',
            interactLabel: 'Flip through the magazines',
          ),
          InteriorProp(
            x: 480,
            y: 270,
            w: 150,
            h: 145,
            color: 0xFF7A3E3E,
            art: 'bookstore_reading_chair.png',
            label: 'READING CHAIR',
            interactLabel: 'Settle into the reading chair',
            sit: true,
            bookstoreRelax: true,
            message:
                'A deep armchair with a lamp beside it. A book lies open '
                'on the arm.',
          ),
          // Study room: study guides, a study desk and the stationery corner.
          InteriorProp(
            x: 1350,
            y: 230,
            w: 110,
            h: 170,
            color: 0xFF4A86E8,
            art: 'bookstore_study.png',
            label: 'STUDY',
            interactLabel: 'Browse study guides',
            message: 'Algebra guides, slightly cheaper than school.',
          ),
          InteriorProp(
            x: 790,
            y: 280,
            w: 190,
            h: 160,
            color: 0xFF8A5A34,
            art: 'bookstore_study_desk.png',
            label: 'STUDY DESK',
            interactLabel: 'Use the study desk',
          ),
          InteriorProp(
            x: 1070,
            y: 200,
            w: 115,
            h: 160,
            color: 0xFF6D9EEB,
            art: 'bookstore_stationery.png',
            label: 'STATIONERY',
            interactLabel: 'Browse the stationery shelf',
          ),
          // Shop floor: new arrivals, the community board, the reading
          // challenge easel, the store radio, orders, the club card and the
          // shop cat by the counter.
          InteriorProp(
            x: 435,
            y: 610,
            w: 200,
            h: 150,
            color: 0xFF7A5538,
            art: 'bookstore_display_table.png',
            label: 'NEW ARRIVALS',
            interactLabel: 'Browse the new arrivals table',
          ),
          InteriorProp(
            x: 60,
            y: 585,
            w: 135,
            h: 150,
            color: 0xFF9C6A38,
            art: 'bookstore_event_board.png',
            label: 'EVENT BOARD',
            interactLabel: 'Read the community board',
          ),
          InteriorProp(
            x: 60,
            y: 750,
            w: 125,
            h: 160,
            color: 0xFF2F4F3F,
            art: 'bookstore_challenge_board.png',
            label: 'CHALLENGE BOARD',
            interactLabel: 'Look at the reading challenge',
          ),
          InteriorProp(
            x: 215,
            y: 800,
            w: 90,
            h: 106,
            color: 0xFF6B4A2E,
            art: 'bookstore_radio.png',
            label: 'RADIO',
            interactLabel: 'Tune the store radio',
          ),
          InteriorProp(
            x: 1015,
            y: 610,
            w: 165,
            h: 124,
            color: 0xFF8A5A34,
            art: 'bookstore_order_desk.png',
            label: 'BOOK ORDERS',
            interactLabel: 'Visit the book order desk',
          ),
          InteriorProp(
            x: 1182,
            y: 630,
            w: 70,
            h: 75,
            color: 0xFFB9A15C,
            art: 'bookstore_club_card.png',
            label: 'CLUB CARD',
            interactLabel: 'Check the readers club card',
          ),
          InteriorProp(
            x: 1455,
            y: 705,
            w: 80,
            h: 75,
            color: 0xFF8A8A8A,
            art: 'bookstore_cat.png',
            label: 'SHOP CAT',
            interactLabel: 'See the shop cat',
          ),
          // The misplaced book moves to a new corner each day.
          InteriorProp(
            x: misplaced[0],
            y: misplaced[1],
            w: 58,
            h: 42,
            color: 0xFFB04A3A,
            art: 'bookstore_misfiled_book.png',
            label: 'MISPLACED BOOK',
            interactLabel: 'Pick up the misplaced book',
          ),
        ],
      );

    case 'supermarket':
      return const InteriorLayout(
        id: 'supermarket',
        title: 'Super Market',
        floorColor: 0xFFF5F5F5,
        wallColor: 0xFF6AA84F,
        trimColor: 0xFF38761D,
        floorStyle: FloorStyle.tile,
        entryMessage: 'Bright aisles and freezer hum.',
        exitMessage: 'You step back outside.',
        // Supermarket layout: a wide centre aisle from the door, the produce
        // room on the left, a frozen foods room at the back-right and the
        // checkout room by the entrance on the right.
        roomLabels: [
          InteriorRoomLabel(text: 'AISLES', x: 600, y: 160, w: 400, h: 34),
          InteriorRoomLabel(text: 'PRODUCE', x: 72, y: 164, w: 400, h: 34),
          InteriorRoomLabel(
            text: 'FROZEN FOODS',
            x: 1118,
            y: 164,
            w: 420,
            h: 34,
          ),
          InteriorRoomLabel(text: 'CHECKOUT', x: 1118, y: 596, w: 400, h: 34),
        ],
        walls: [
          InteriorWall(x: 520, y: 150, w: 20, h: 210),
          InteriorWall(x: 520, y: 470, w: 20, h: 506),
          InteriorWall(x: 1060, y: 150, w: 20, h: 160),
          InteriorWall(x: 1060, y: 420, w: 20, h: 280),
          InteriorWall(x: 1060, y: 810, w: 20, h: 166),
          InteriorWall(x: 1080, y: 560, w: 496, h: 20),
        ],
        paths: [
          InteriorPath(
            x: 540,
            y: 150,
            w: 520,
            h: 826,
            color: 0x66E4F0E1,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 496,
            h: 826,
            color: 0x66E8F2D6,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1080,
            y: 150,
            w: 496,
            h: 410,
            color: 0x66D9ECF7,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1080,
            y: 580,
            w: 496,
            h: 396,
            color: 0x66F5E7CF,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 520,
            y: 360,
            w: 20,
            h: 110,
            color: 0x80E4F0E1,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 310,
            w: 20,
            h: 110,
            color: 0x80E4F0E1,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 700,
            w: 20,
            h: 110,
            color: 0x80E4F0E1,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Ate Mila',
            x: 1160,
            y: 840,
            facing: 1,
            shirt: 0xFF93C47D,
            message: 'Paper or plastic? Both are fine.',
          ),
          InteriorNpc(
            name: 'Lito',
            x: 620,
            y: 540,
            facing: 1,
            walkToX: 980,
            walkToY: 540,
            shirt: 0xFFE06666,
            message: 'I only came in for milk. Look at my basket.',
          ),
          InteriorNpc(
            name: 'Jun',
            x: 1160,
            y: 430,
            facing: 1,
            shirt: 0xFF76A5AF,
            message: 'Frozen goods arrive every Tuesday.',
          ),
        ],
        props: [
          InteriorProp(
            x: 1237,
            y: 690,
            w: 162,
            h: 90,
            color: 0xFFE69138,
            art: 'supermarket_checkout.png',
            label: 'CHECKOUT',
            interactLabel: 'Step into the supermarket',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 197,
            y: 280,
            w: 150,
            h: 80,
            color: 0xFFE06666,
            art: 'supermarket_produce.png',
            label: 'PRODUCE',
            interactLabel: 'Look at the produce',
            message: 'Fresh fruit, cheap and sweet.',
          ),
          InteriorProp(
            x: 1253,
            y: 260,
            w: 150,
            h: 80,
            color: 0xFF6FA8DC,
            art: 'supermarket_freezer.png',
            label: 'FREEZER',
            interactLabel: 'Look in the freezer',
            message: 'Ice cream you cannot afford yet.',
          ),
          InteriorProp(
            x: 60,
            y: 520,
            w: 144,
            h: 154,
            color: 0xFFC79A6B,
            art: 'supermarket_deals_board.png',
            label: 'DAILY DEALS',
            interactLabel: 'Read the daily deals board',
          ),
          InteriorProp(
            x: 80,
            y: 760,
            w: 190,
            h: 110,
            color: 0xFF6A9A6A,
            art: 'town_sofa.png',
            label: 'STAFF SOFA',
            interactLabel: 'Sit on the staff sofa',
            townRelax: 'supermarket',
          ),
          InteriorProp(
            x: 400,
            y: 620,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 400,
            y: 800,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
          InteriorProp(
            x: 1160,
            y: 290,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(x: 690, width: 230, curtains: false),
          InteriorWindow(x: 1240, width: 180, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 40,
            y: 730,
            w: 280,
            h: 170,
            color: 0xFFA8C8A8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 760, y: 330, w: 280, h: 160),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1280,
            y: 350,
            w: 260,
            h: 150,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1260,
            y: 720,
            w: 300,
            h: 150,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 300, y: 470, w: 260, h: 140),
        ],
      );

    case 'pizzahut':
      return const InteriorLayout(
        id: 'pizzahut',
        title: 'Pizza Hut',
        floorColor: 0xFFF4E6D0,
        wallColor: 0xFFE06666,
        trimColor: 0xFF922B21,
        floorStyle: FloorStyle.checker,
        floorAccent: 0xFFD05C4F,
        entryMessage: 'Cheese, tomato, and a roaring oven.',
        exitMessage: 'You step back outside.',
        // Pizzeria layout: the order kitchen at the back centre behind a wide
        // arch, a booth nook on the left, family booths on the right, and the
        // entry hall between them.
        roomLabels: [
          InteriorRoomLabel(text: 'KITCHEN', x: 640, y: 164, w: 320, h: 34),
          InteriorRoomLabel(text: 'BOOTH NOOK', x: 72, y: 164, w: 380, h: 34),
          InteriorRoomLabel(
            text: 'FAMILY BOOTHS',
            x: 1128,
            y: 164,
            w: 420,
            h: 34,
          ),
          InteriorRoomLabel(text: 'ORDER HERE', x: 620, y: 600, w: 360, h: 34),
        ],
        walls: [
          InteriorWall(x: 500, y: 150, w: 20, h: 550),
          InteriorWall(x: 500, y: 810, w: 20, h: 166),
          InteriorWall(x: 1080, y: 150, w: 20, h: 550),
          InteriorWall(x: 1080, y: 810, w: 20, h: 166),
          InteriorWall(x: 520, y: 560, w: 120, h: 20),
          InteriorWall(x: 960, y: 560, w: 120, h: 20),
        ],
        paths: [
          InteriorPath(
            x: 520,
            y: 150,
            w: 560,
            h: 826,
            color: 0x66FBF0DC,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 476,
            h: 826,
            color: 0x66F7E0D8,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1100,
            y: 150,
            w: 476,
            h: 826,
            color: 0x66F7E7D2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 500,
            y: 700,
            w: 20,
            h: 110,
            color: 0x80FBF0DC,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1080,
            y: 700,
            w: 20,
            h: 110,
            color: 0x80FBF0DC,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 640,
            y: 560,
            w: 320,
            h: 20,
            color: 0x80FBF0DC,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Ate Crissa',
            x: 580,
            y: 410,
            facing: 1,
            shirt: 0xFFE06666,
            message: 'The oven is hot. Stand back a little.',
          ),
          InteriorNpc(
            name: 'Kuya Dino',
            x: 390,
            y: 820,
            facing: -1,
            shirt: 0xFF6D9EEB,
            message: 'The booth by the wall is the best seat.',
          ),
          InteriorNpc(
            name: 'Marco',
            x: 580,
            y: 690,
            facing: 1,
            walkToX: 1020,
            walkToY: 690,
            shirt: 0xFFF6B26B,
            message: 'One pepperoni special, coming up.',
          ),
        ],
        props: [
          InteriorProp(
            x: 700,
            y: 240,
            w: 200,
            h: 100,
            color: 0xFFB45F06,
            art: 'pizzahut_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step into Pizza Hut',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 197,
            y: 690,
            w: 130,
            h: 85,
            color: 0xFFC79A6B,
            art: 'pizzahut_booth.png',
            label: 'BOOTH',
            interactLabel: 'Sit in the booth',
            message: 'Red vinyl seats, slightly sticky.',
            townRelax: 'pizzahut',
          ),
          InteriorProp(
            x: 1273,
            y: 690,
            w: 130,
            h: 85,
            color: 0xFFC79A6B,
            art: 'pizzahut_booth.png',
            label: 'BOOTH',
            interactLabel: 'Sit in the booth',
            message: 'A view of the oven from here.',
          ),
          InteriorProp(
            x: 80,
            y: 240,
            w: 140,
            h: 154,
            color: 0xFFC79A6B,
            art: 'pizzahut_special_board.png',
            label: 'SPECIAL BOARD',
            interactLabel: 'Read today’s pizza special',
          ),
          InteriorProp(
            x: 1370,
            y: 250,
            w: 140,
            h: 92,
            color: 0xFFC79A6B,
            art: 'pizzahut_booth.png',
            label: 'BOOTH',
            interactLabel: 'Sit in the booth',
            message: 'A sunny booth for two.',
          ),
          InteriorProp(
            x: 390,
            y: 820,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
          InteriorProp(
            x: 1410,
            y: 840,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
        ],
        windows: [
          InteriorWindow(x: 80, width: 170, curtains: true),
          InteriorWindow(x: 730, width: 180, curtains: true),
          InteriorWindow(x: 1250, width: 180, curtains: true),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 150,
            y: 650,
            w: 230,
            h: 160,
            color: 0xFFB45F5F,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 760, y: 320, w: 280, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 280,
            y: 720,
            w: 280,
            h: 140,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1340,
            y: 720,
            w: 280,
            h: 140,
          ),
        ],
      );

    case 'hospital':
      return const InteriorLayout(
        id: 'hospital',
        title: 'Hospital',
        floorColor: 0xFFF5F5F5,
        wallColor: 0xFFF1F1F1,
        trimColor: 0xFFE06666,
        floorStyle: FloorStyle.tile,
        entryMessage: 'Antiseptic quiet. A reception desk glows ahead.',
        exitMessage: 'You step back outside.',
        // Top-down clinic floor plan: the front door opens into a waiting
        // lobby, a corridor runs left-right across the middle, and each
        // department has its own room off the corridor (consultation,
        // reception and recovery at the back; ward and pharmacy at the
        // front; the lobby in the centre front).
        roomLabels: [
          InteriorRoomLabel(text: 'CONSULTATION', x: 72, y: 154, w: 380, h: 34),
          InteriorRoomLabel(text: 'RECEPTION', x: 630, y: 154, w: 340, h: 34),
          InteriorRoomLabel(text: 'RECOVERY', x: 1160, y: 154, w: 360, h: 34),
          InteriorRoomLabel(text: 'WARD', x: 132, y: 652, w: 300, h: 34),
          InteriorRoomLabel(text: 'PHARMACY', x: 1168, y: 652, w: 300, h: 34),
        ],
        walls: [
          // Corridor top wall (y 460-480), with a doorway to each back
          // room: consultation, reception and recovery.
          InteriorWall(x: 24, y: 460, w: 186, h: 20),
          InteriorWall(x: 320, y: 460, w: 420, h: 20),
          InteriorWall(x: 860, y: 460, w: 420, h: 20),
          InteriorWall(x: 1390, y: 460, w: 186, h: 20),
          // Corridor bottom wall (y 620-640), with the ward door, the
          // wide lobby opening and the pharmacy door.
          InteriorWall(x: 24, y: 620, w: 196, h: 20),
          InteriorWall(x: 330, y: 620, w: 320, h: 20),
          InteriorWall(x: 950, y: 620, w: 320, h: 20),
          InteriorWall(x: 1380, y: 620, w: 196, h: 20),
          // Room dividers above and below the corridor.
          InteriorWall(x: 500, y: 150, w: 20, h: 310),
          InteriorWall(x: 1080, y: 150, w: 20, h: 310),
          InteriorWall(x: 540, y: 640, w: 20, h: 336),
          InteriorWall(x: 1040, y: 640, w: 20, h: 336),
        ],
        paths: [
          // Soft tinted floor zones keep each room easy to read from above.
          InteriorPath(
            x: 24,
            y: 480,
            w: 1552,
            h: 140,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 560,
            y: 640,
            w: 480,
            h: 336,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 476,
            h: 310,
            color: 0x66F0E8D0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 520,
            y: 150,
            w: 560,
            h: 310,
            color: 0x66CFE6F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1100,
            y: 150,
            w: 476,
            h: 310,
            color: 0x66DCD3F0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 640,
            w: 516,
            h: 336,
            color: 0x66CDEDE7,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 640,
            w: 516,
            h: 336,
            color: 0x66D6EBCB,
            style: PathStyle.zone,
          ),
          // Doorway thresholds in the corridor colour.
          InteriorPath(
            x: 210,
            y: 460,
            w: 110,
            h: 20,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 740,
            y: 460,
            w: 120,
            h: 20,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1280,
            y: 460,
            w: 110,
            h: 20,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 220,
            y: 620,
            w: 110,
            h: 20,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 650,
            y: 620,
            w: 300,
            h: 20,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1270,
            y: 620,
            w: 110,
            h: 20,
            color: 0x80CFE8F2,
            style: PathStyle.zone,
          ),
        ],
        npcs: [
          InteriorNpc(
            name: 'Nurse Grace',
            x: 600,
            y: 360,
            facing: 1,
            shirt: 0xFFA8DADC,
            message: 'Please sign in at the reception desk.',
          ),
          InteriorNpc(
            name: 'Dok Tino',
            x: 260,
            y: 555,
            walkToX: 1360,
            walkToY: 555,
            shirt: 0xFF4A86E8,
            message: 'Wash your hands. Sleep well. That is my advice.',
          ),
          InteriorNpc(
            name: 'Lolo Kiko',
            x: 475,
            y: 835,
            facing: -1,
            shirt: 0xFF76A5AF,
            message: 'The beds are neat. Too neat, if you ask me.',
          ),
        ],
        props: [
          InteriorProp(
            x: 675,
            y: 240,
            w: 250,
            h: 139,
            color: 0xFF6FA8DC,
            art: 'hospital_reception.png',
            label: 'RECEPTION',
            interactLabel: 'Step into the hospital',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 295,
            y: 235,
            w: 185,
            h: 168,
            color: 0xFFA8DADC,
            art: 'hospital_exam.png',
            label: 'CONSULTATION',
            interactLabel: 'Look at the exam room',
            message: 'A stethoscope, a desk and a fresh exam bed.',
          ),
          InteriorProp(
            x: 152,
            y: 750,
            w: 260,
            h: 130,
            color: 0xFFB7B7B7,
            art: 'hospital_beds.png',
            label: 'BEDS',
            interactLabel: 'Look at the ward',
            message: 'Neat rows of empty beds.',
          ),
          InteriorProp(
            x: 1213,
            y: 245,
            w: 250,
            h: 125,
            color: 0xFFB7B7B7,
            art: 'hospital_beds.png',
            label: 'RECOVERY',
            interactLabel: 'Look at the recovery room',
            message: 'Fresh sheets waiting for the next patient.',
          ),
          InteriorProp(
            x: 1183,
            y: 745,
            w: 270,
            h: 135,
            color: 0xFFA8DADC,
            art: 'hospital_pharmacy.png',
            label: 'PHARMACY',
            interactLabel: 'Look at the pharmacy',
            message: 'Vitamins behind glass.',
          ),
          InteriorProp(
            x: 575,
            y: 770,
            w: 140,
            h: 96,
            color: 0xFF9FD8CC,
            art: 'hospital_waiting.png',
            label: 'WAITING CHAIRS',
            interactLabel: 'Sit on the waiting chairs',
            message: 'Comfortable chairs. The queue is short today.',
            townRelax: 'hospital',
          ),
          InteriorProp(
            x: 885,
            y: 770,
            w: 140,
            h: 96,
            color: 0xFF9FD8CC,
            art: 'hospital_waiting.png',
            label: 'WAITING CHAIRS',
            interactLabel: 'Sit on the waiting chairs',
            message: 'Comfortable chairs. The queue is short today.',
            townRelax: 'hospital',
          ),
          InteriorProp(
            x: 60,
            y: 250,
            w: 130,
            h: 144,
            color: 0xFFC79A6B,
            art: 'hospital_schedule_board.png',
            label: 'SCHEDULE',
            interactLabel: 'Read the clinic schedule',
          ),
          InteriorProp(
            x: 770,
            y: 640,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
          InteriorProp(
            x: 64,
            y: 760,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1460,
            y: 720,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
        ],
        windows: [
          InteriorWindow(x: 250, width: 170, curtains: false),
          InteriorWindow(x: 650, width: 180, curtains: false),
          InteriorWindow(x: 1210, width: 190, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 520,
            y: 720,
            w: 560,
            h: 180,
            color: 0xFFA8CFC8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 400, y: 330, w: 320, h: 160),
          InteriorFloorMark(FloorMarkKind.lamp, x: 800, y: 300, w: 300, h: 150),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1300,
            y: 330,
            w: 300,
            h: 160,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 280, y: 820, w: 300, h: 150),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1320,
            y: 820,
            w: 300,
            h: 150,
          ),
        ],
      );

    case 'restaurant':
      return const InteriorLayout(
        id: 'restaurant',
        title: 'Restaurant',
        floorColor: 0xFFE8D5B7,
        wallColor: 0xFFE69138,
        trimColor: 0xFFB45F06,
        floorStyle: FloorStyle.wood,
        entryMessage: 'Sizzling garlic and warm lights.',
        exitMessage: 'You step back outside.',
        // Restaurant layout: the kitchen room at the back-left with the pass
        // counter, a private dining room at the back-right, and an L-shaped
        // main dining floor wrapping across the front.
        roomLabels: [
          InteriorRoomLabel(text: 'KITCHEN', x: 122, y: 164, w: 480, h: 34),
          InteriorRoomLabel(
            text: 'PRIVATE ROOM',
            x: 858,
            y: 164,
            w: 580,
            h: 34,
          ),
          InteriorRoomLabel(text: 'MAIN DINING', x: 580, y: 830, w: 440, h: 34),
        ],
        walls: [
          InteriorWall(x: 24, y: 440, w: 236, h: 20),
          InteriorWall(x: 370, y: 440, w: 330, h: 20),
          InteriorWall(x: 700, y: 150, w: 20, h: 430),
          InteriorWall(x: 720, y: 560, w: 340, h: 20),
          InteriorWall(x: 1170, y: 560, w: 406, h: 20),
        ],
        paths: [
          InteriorPath(
            x: 24,
            y: 150,
            w: 676,
            h: 290,
            color: 0x66F5E6CF,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 720,
            y: 150,
            w: 856,
            h: 410,
            color: 0x66F0DDE0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 460,
            w: 696,
            h: 516,
            color: 0x66F3E0C4,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 720,
            y: 580,
            w: 856,
            h: 396,
            color: 0x66F3E0C4,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 260,
            y: 440,
            w: 110,
            h: 20,
            color: 0x80F3E0C4,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1060,
            y: 560,
            w: 110,
            h: 20,
            color: 0x80F3E0C4,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Chef Mario',
            x: 560,
            y: 410,
            facing: -1,
            shirt: 0xFFE06666,
            message: 'Taste this sauce. It needs more garlic.',
          ),
          InteriorNpc(
            name: 'Ana',
            x: 220,
            y: 860,
            facing: 1,
            walkToX: 1120,
            walkToY: 860,
            shirt: 0xFF8E7CC3,
            message: 'Table for two? Right this way.',
          ),
          InteriorNpc(
            name: 'Liza',
            x: 1310,
            y: 380,
            facing: -1,
            shirt: 0xFFC27BA0,
            message: 'I hear the pasta is very good here.',
          ),
        ],
        props: [
          InteriorProp(
            x: 262,
            y: 250,
            w: 200,
            h: 90,
            color: 0xFFB45F06,
            art: 'restaurant_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step into the restaurant',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 1096,
            y: 270,
            w: 105,
            h: 85,
            color: 0xFFC79A6B,
            art: 'restaurant_table.png',
            label: 'TABLE',
            interactLabel: 'Look at the table',
            message: 'Set for two, candles unlit.',
          ),
          InteriorProp(
            x: 300,
            y: 660,
            w: 105,
            h: 85,
            color: 0xFFC79A6B,
            art: 'restaurant_table.png',
            label: 'TABLE',
            interactLabel: 'Look at the table',
            message: 'A family finishing dessert.',
          ),
          InteriorProp(
            x: 64,
            y: 250,
            w: 140,
            h: 154,
            color: 0xFFC79A6B,
            art: 'restaurant_menu_board.png',
            label: 'MENU BOARD',
            interactLabel: 'Read today’s menu board',
          ),
          InteriorProp(
            x: 1210,
            y: 710,
            w: 190,
            h: 110,
            color: 0xFF8C5A3C,
            art: 'town_sofa.png',
            label: 'LOUNGE SOFA',
            interactLabel: 'Sit on the lounge sofa',
            townRelax: 'restaurant',
          ),
          InteriorProp(
            x: 1000,
            y: 690,
            w: 105,
            h: 85,
            color: 0xFFC79A6B,
            art: 'restaurant_table.png',
            label: 'TABLE',
            interactLabel: 'Look at the table',
            message: 'A quiet table near the kitchen.',
          ),
          InteriorProp(
            x: 850,
            y: 280,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1460,
            y: 700,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
        ],
        windows: [
          InteriorWindow(x: 120, width: 190, curtains: true),
          InteriorWindow(x: 900, width: 180, curtains: true),
          InteriorWindow(x: 1280, width: 180, curtains: true),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 920,
            y: 660,
            w: 280,
            h: 190,
            color: 0xFFB5805A,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 360, y: 320, w: 260, h: 150),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1150,
            y: 350,
            w: 360,
            h: 160,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 360,
            y: 720,
            w: 300,
            h: 150,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1260,
            y: 760,
            w: 320,
            h: 140,
          ),
        ],
      );

    case 'laundry':
      return const InteriorLayout(
        id: 'laundry',
        title: 'Laundry Shop',
        floorColor: 0xFFE8F4FD,
        wallColor: 0xFF6FA8DC,
        trimColor: 0xFF2E5F8A,
        floorStyle: FloorStyle.tile,
        entryMessage: 'Warm steam and detergent.',
        exitMessage: 'You step back outside.',
        // Laundromat layout: a wash room at the back-left, a dry room at the
        // back-right, and a wide service hall across the front with the
        // counter on the right.
        roomLabels: [
          InteriorRoomLabel(text: 'WASH ROOM', x: 122, y: 164, w: 500, h: 34),
          InteriorRoomLabel(text: 'DRY ROOM', x: 888, y: 164, w: 500, h: 34),
          InteriorRoomLabel(
            text: 'SERVICE HALL',
            x: 600,
            y: 600,
            w: 400,
            h: 34,
          ),
        ],
        walls: [
          InteriorWall(x: 24, y: 560, w: 236, h: 20),
          InteriorWall(x: 370, y: 560, w: 670, h: 20),
          InteriorWall(x: 1150, y: 560, w: 426, h: 20),
          InteriorWall(x: 700, y: 150, w: 20, h: 410),
        ],
        paths: [
          InteriorPath(
            x: 24,
            y: 150,
            w: 676,
            h: 410,
            color: 0x66D3E6F3,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 720,
            y: 150,
            w: 856,
            h: 410,
            color: 0x66F3E6D3,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 580,
            w: 1552,
            h: 396,
            color: 0x66DCEBF5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 260,
            y: 560,
            w: 110,
            h: 20,
            color: 0x80DCEBF5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1040,
            y: 560,
            w: 110,
            h: 20,
            color: 0x80DCEBF5,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Ate Labandera',
            x: 1080,
            y: 800,
            facing: 1,
            shirt: 0xFF76A5AF,
            message: 'Wash, dry, fold. Twenty minutes.',
          ),
          InteriorNpc(
            name: 'Nena',
            x: 520,
            y: 400,
            facing: -1,
            shirt: 0xFFC27BA0,
            message: 'My towels are still spinning.',
          ),
          InteriorNpc(
            name: 'Lolo Pepe',
            x: 200,
            y: 700,
            facing: 1,
            walkToX: 900,
            walkToY: 700,
            shirt: 0xFF93C47D,
            message: 'I bring my lucky shirt here every week.',
          ),
        ],
        props: [
          InteriorProp(
            x: 1180,
            y: 700,
            w: 200,
            h: 100,
            color: 0xFF8E7CC3,
            art: 'laundry_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step into the laundry',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 262,
            y: 300,
            w: 200,
            h: 64,
            color: 0xFFB7B7B7,
            art: 'laundry_washers.png',
            label: 'WASHERS',
            interactLabel: 'Watch the washers',
            message: 'Hypnotic spinning drums.',
          ),
          InteriorProp(
            x: 1048,
            y: 300,
            w: 200,
            h: 64,
            color: 0xFF999999,
            art: 'laundry_dryers.png',
            label: 'DRYERS',
            interactLabel: 'Feel the warm air',
            message: 'Warm air and lint.',
          ),
          InteriorProp(
            x: 80,
            y: 380,
            w: 136,
            h: 154,
            color: 0xFFC79A6B,
            art: 'laundry_lost_sock_board.png',
            label: 'LOST SOCK BOARD',
            interactLabel: 'Check the lost sock board',
          ),
          InteriorProp(
            x: 490,
            y: 300,
            w: 190,
            h: 62,
            color: 0xFF999999,
            art: 'laundry_washers.png',
            label: 'WASHERS',
            interactLabel: 'Check the washers',
            message: 'A second row of washers, all spinning.',
          ),
          InteriorProp(
            x: 1270,
            y: 300,
            w: 180,
            h: 60,
            color: 0xFF999999,
            art: 'laundry_dryers.png',
            label: 'DRYERS',
            interactLabel: 'Check the dryers',
            message: 'Another row of warm dryers.',
          ),
          InteriorProp(
            x: 80,
            y: 720,
            w: 190,
            h: 110,
            color: 0xFF6E93A8,
            art: 'town_sofa.png',
            label: 'WAITING SOFA',
            interactLabel: 'Sit on the waiting sofa',
            townRelax: 'laundry',
          ),
          InteriorProp(
            x: 600,
            y: 650,
            w: 76,
            h: 104,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 1450,
            y: 720,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(x: 110, width: 190, curtains: true),
          InteriorWindow(x: 1040, width: 190, curtains: true),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 50,
            y: 690,
            w: 280,
            h: 170,
            color: 0xFFA8C0D0,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 360, y: 340, w: 300, h: 130),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1100,
            y: 340,
            w: 300,
            h: 130,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1280,
            y: 760,
            w: 300,
            h: 140,
          ),
        ],
      );

    case 'police':
      return const InteriorLayout(
        id: 'police',
        title: 'Police Station',
        floorColor: 0xFFE0E6ED,
        wallColor: 0xFF4A86E8,
        trimColor: 0xFF1D3557,
        floorStyle: FloorStyle.tile,
        entryMessage: 'A calm front desk under fluorescent lights.',
        exitMessage: 'You step back outside.',
        // Station layout: a central front desk hall from the door, a waiting
        // area with the notice board on the left, and the holding cells room
        // on the right.
        roomLabels: [
          InteriorRoomLabel(text: 'WAITING AREA', x: 72, y: 164, w: 440, h: 34),
          InteriorRoomLabel(text: 'FRONT DESK', x: 640, y: 164, w: 320, h: 34),
          InteriorRoomLabel(
            text: 'HOLDING CELLS',
            x: 1088,
            y: 164,
            w: 440,
            h: 34,
          ),
        ],
        walls: [
          InteriorWall(x: 560, y: 150, w: 20, h: 410),
          InteriorWall(x: 560, y: 670, w: 20, h: 306),
          InteriorWall(x: 1020, y: 150, w: 20, h: 370),
          InteriorWall(x: 1020, y: 630, w: 20, h: 346),
        ],
        paths: [
          InteriorPath(
            x: 580,
            y: 150,
            w: 440,
            h: 826,
            color: 0x66DCE4EE,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 536,
            h: 826,
            color: 0x66E9EDF3,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1040,
            y: 150,
            w: 536,
            h: 826,
            color: 0x66E0E6EA,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 560,
            y: 560,
            w: 20,
            h: 110,
            color: 0x80DCE4EE,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1020,
            y: 520,
            w: 20,
            h: 110,
            color: 0x80DCE4EE,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Officer Reyes',
            x: 960,
            y: 420,
            facing: -1,
            shirt: 0xFF1D3557,
            message: 'Lost something? File a report at the desk.',
          ),
          InteriorNpc(
            name: 'Sarge',
            x: 1160,
            y: 480,
            facing: 1,
            shirt: 0xFF4A86E8,
            message: 'Cells are empty. Keep it that way.',
          ),
          InteriorNpc(
            name: 'Nena',
            x: 430,
            y: 460,
            facing: -1,
            shirt: 0xFFF6B26B,
            message: 'I am just reading the notices.',
          ),
        ],
        props: [
          InteriorProp(
            x: 700,
            y: 240,
            w: 200,
            h: 100,
            color: 0xFF1D3557,
            art: 'police_desk.png',
            label: 'DESK',
            interactLabel: 'Step into the station',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 217,
            y: 300,
            w: 150,
            h: 85,
            color: 0xFF8E8E8E,
            art: 'police_notice.png',
            label: 'NOTICE',
            interactLabel: 'Read the notice board',
            message: 'Lost pets, found bikes, event permits.',
          ),
          InteriorProp(
            x: 1233,
            y: 330,
            w: 150,
            h: 85,
            color: 0xFFB7B7B7,
            art: 'police_cells.png',
            label: 'CELLS',
            interactLabel: 'Glance at the cells',
            message: 'Empty. Stay out of trouble.',
          ),
          InteriorProp(
            x: 60,
            y: 580,
            w: 144,
            h: 154,
            color: 0xFFC79A6B,
            art: 'police_blotter.png',
            label: 'BLOTTER',
            interactLabel: 'Read the daily blotter',
          ),
          InteriorProp(
            x: 330,
            y: 720,
            w: 190,
            h: 110,
            color: 0xFF5F7A99,
            art: 'town_sofa.png',
            label: 'WAITING SOFA',
            interactLabel: 'Sit on the waiting sofa',
            townRelax: 'police',
          ),
          InteriorProp(
            x: 930,
            y: 620,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
          InteriorProp(
            x: 1460,
            y: 720,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
        ],
        windows: [
          InteriorWindow(x: 100, width: 170, curtains: false),
          InteriorWindow(x: 640, width: 180, curtains: false),
          InteriorWindow(x: 1200, width: 180, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 290,
            y: 690,
            w: 280,
            h: 170,
            color: 0xFF8B9BB0,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 800, y: 300, w: 280, h: 150),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 290,
            y: 350,
            w: 300,
            h: 150,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1220,
            y: 380,
            w: 280,
            h: 150,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1220,
            y: 720,
            w: 300,
            h: 140,
          ),
        ],
      );

    case 'computer':
      return const InteriorLayout(
        id: 'computer',
        title: 'Computer Center',
        floorColor: 0xFFE8E4F0,
        wallColor: 0xFF8E7CC3,
        trimColor: 0xFF5B4B8A,
        floorStyle: FloorStyle.tile,
        entryMessage: 'Rows of monitors hum softly.',
        exitMessage: 'You step back outside.',
        // Computer center layout: a cross-shaped service hall with the
        // counter at the back centre, PC room A in the top-left corner and
        // PC room B in the bottom-right corner.
        roomLabels: [
          InteriorRoomLabel(text: 'PC ROOM A', x: 62, y: 164, w: 400, h: 34),
          InteriorRoomLabel(text: 'PC ROOM B', x: 1138, y: 596, w: 400, h: 34),
          InteriorRoomLabel(
            text: 'SERVICE HALL',
            x: 620,
            y: 160,
            w: 360,
            h: 34,
          ),
        ],
        walls: [
          InteriorWall(x: 500, y: 150, w: 20, h: 150),
          InteriorWall(x: 500, y: 410, w: 20, h: 150),
          InteriorWall(x: 24, y: 560, w: 496, h: 20),
          InteriorWall(x: 1080, y: 580, w: 20, h: 140),
          InteriorWall(x: 1080, y: 830, w: 20, h: 146),
          InteriorWall(x: 1080, y: 560, w: 496, h: 20),
        ],
        paths: [
          InteriorPath(
            x: 24,
            y: 150,
            w: 476,
            h: 410,
            color: 0x66D9D2EE,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1100,
            y: 580,
            w: 476,
            h: 396,
            color: 0x66D9E2F5,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 520,
            y: 150,
            w: 560,
            h: 826,
            color: 0x66E5E0F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 580,
            w: 496,
            h: 396,
            color: 0x66E5E0F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1080,
            y: 150,
            w: 496,
            h: 410,
            color: 0x66E5E0F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 500,
            y: 300,
            w: 20,
            h: 110,
            color: 0x80E5E0F2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1080,
            y: 720,
            w: 20,
            h: 110,
            color: 0x80E5E0F2,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Tech Kae',
            x: 1000,
            y: 400,
            facing: -1,
            shirt: 0xFF8E7CC3,
            message: 'Number seven has the best chair.',
          ),
          InteriorNpc(
            name: 'Migs',
            x: 420,
            y: 450,
            facing: -1,
            shirt: 0xFF6D9EEB,
            message: 'I was so close to the high score.',
          ),
          InteriorNpc(
            name: 'Bea',
            x: 1470,
            y: 840,
            facing: -1,
            shirt: 0xFFC27BA0,
            message: 'Printing costs two pesos a page.',
          ),
        ],
        props: [
          InteriorProp(
            x: 700,
            y: 240,
            w: 200,
            h: 100,
            color: 0xFF444444,
            art: 'computer_counter.png',
            label: 'COUNTER',
            interactLabel: 'Step into the computer center',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 161,
            y: 300,
            w: 202,
            h: 63,
            color: 0xFF2B2B2B,
            art: 'computer_pcs.png',
            label: 'PCS',
            interactLabel: 'Use a PC',
            message: 'Someone left a game paused.',
          ),
          InteriorProp(
            x: 1237,
            y: 700,
            w: 202,
            h: 63,
            color: 0xFF2B2B2B,
            art: 'computer_pcs.png',
            label: 'PCS',
            interactLabel: 'Use a PC',
            message: 'Homework tabs and chat windows.',
          ),
          InteriorProp(
            x: 60,
            y: 400,
            w: 136,
            h: 148,
            color: 0xFFC79A6B,
            art: 'computer_ticket_board.png',
            label: 'TICKET BOARD',
            interactLabel: 'Read the service ticket board',
          ),
          InteriorProp(
            x: 80,
            y: 760,
            w: 190,
            h: 110,
            color: 0xFF4A5D7A,
            art: 'town_sofa.png',
            label: 'BREAK SOFA',
            interactLabel: 'Sit on the break sofa',
            townRelax: 'computer',
          ),
          InteriorProp(
            x: 390,
            y: 700,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
          InteriorProp(
            x: 530,
            y: 760,
            w: 76,
            h: 104,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
          InteriorProp(
            x: 960,
            y: 640,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
        ],
        windows: [
          InteriorWindow(x: 110, width: 160, curtains: false),
          InteriorWindow(x: 660, width: 180, curtains: false),
          InteriorWindow(x: 1220, width: 190, curtains: false),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 50,
            y: 730,
            w: 280,
            h: 170,
            color: 0xFF8B9BB0,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 800, y: 300, w: 280, h: 140),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 300,
            y: 360,
            w: 300,
            h: 140,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1340,
            y: 380,
            w: 280,
            h: 140,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1330,
            y: 760,
            w: 280,
            h: 140,
          ),
        ],
      );

    case 'amusement':
      return const InteriorLayout(
        id: 'amusement',
        title: 'Amusement Park',
        floorColor: 0xFFFFF3D6,
        wallColor: 0xFFFFD966,
        trimColor: 0xFFE69138,
        floorStyle: FloorStyle.checker,
        floorAccent: 0xFFFFD97A,
        entryMessage: 'Music, spinning lights, popcorn.',
        exitMessage: 'You step back outside.',
        // Fairground layout: ticket booth on the back wall, rides on the
        // left, midway games on the right, a candy-striped centre path
        // from the door, and open squares in front of every stall.
        paths: [
          InteriorPath(
            x: 640,
            y: 420,
            w: 320,
            h: 556,
            color: 0xFFF3B65A,
            borderColor: 0xFFD98E3A,
          ),
        ],
        npcs: [
          InteriorNpc(
            name: 'Ticket Ate',
            x: 1030,
            y: 320,
            facing: -1,
            shirt: 0xFFE06666,
            message: 'One wristband? It covers all rides.',
          ),
          InteriorNpc(
            name: 'Kid Migs',
            x: 260,
            y: 490,
            walkToX: 1340,
            walkToY: 490,
            speed: 56,
            shirt: 0xFFF6B26B,
            message: 'I want to ride the coaster three times!',
          ),
          InteriorNpc(
            name: 'Parent Lito',
            x: 500,
            y: 660,
            facing: -1,
            shirt: 0xFF6D9EEB,
            message: 'Hold on tight, and stay near me.',
          ),
        ],
        props: [
          InteriorProp(
            x: 700,
            y: 245,
            w: 200,
            h: 110,
            color: 0xFFE06666,
            art: 'amusement_tickets.png',
            label: 'TICKETS',
            interactLabel: 'Step into the amusement park',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 198,
            y: 613,
            w: 175,
            h: 85,
            color: 0xFF6FA8DC,
            art: 'amusement_rides.png',
            label: 'RIDES',
            interactLabel: 'Watch the rides',
            message: 'The coaster rattles overhead.',
          ),
          InteriorProp(
            x: 1228,
            y: 613,
            w: 175,
            h: 85,
            color: 0xFF93C47D,
            art: 'amusement_games.png',
            label: 'GAMES',
            interactLabel: 'Play a midway game',
            message: 'Nobody ever wins the giant plush.',
          ),
          InteriorProp(
            x: 1150,
            y: 240,
            w: 166,
            h: 144,
            color: 0xFFE69138,
            art: 'amusement_prize_booth.png',
            label: 'PRIZE BOOTH',
            interactLabel: 'Visit the prize booth',
          ),
          InteriorProp(
            x: 80,
            y: 760,
            w: 170,
            h: 62,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Sit on the bench',
            townRelax: 'amusement',
          ),
          InteriorProp(
            x: 1320,
            y: 800,
            w: 170,
            h: 62,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BENCH',
            interactLabel: 'Sit on the bench',
            message: 'The parade passes right by here.',
          ),
          InteriorProp(
            x: 430,
            y: 240,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
        ],
        floorMarks: [
          InteriorFloorMark(FloorMarkKind.lamp, x: 760, y: 320, w: 300, h: 160),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 280,
            y: 680,
            w: 300,
            h: 140,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1310,
            y: 680,
            w: 300,
            h: 140,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 760, y: 720, w: 260, h: 140),
        ],
      );

    case 'beach':
      return const InteriorLayout(
        id: 'beach',
        title: 'Beach',
        floorColor: 0xFFFFF3D6,
        wallColor: 0xFF4DD0E1,
        trimColor: 0xFF2E9BB5,
        floorStyle: FloorStyle.sand,
        entryMessage: 'Salt air, gulls, warm sand.',
        exitMessage: 'You step back outside.',
        // Beach layout: lifeguard tower centred at the back, a shaded
        // umbrella spot on the left, the shore on the right, and a wooden
        // boardwalk from the door to the tower so sand stays off your feet.
        paths: [
          InteriorPath(
            x: 690,
            y: 420,
            w: 220,
            h: 556,
            color: 0xFFC99A63,
            borderColor: 0xFF8F6A3E,
            style: PathStyle.boardwalk,
          ),
        ],
        npcs: [
          InteriorNpc(
            name: 'Lifeguard Ariel',
            x: 1020,
            y: 330,
            facing: -1,
            shirt: 0xFFE06666,
            message: 'Swim between the flags, okay?',
          ),
          InteriorNpc(
            name: 'Nena',
            x: 260,
            y: 505,
            walkToX: 1350,
            walkToY: 505,
            shirt: 0xFF76A5AF,
            message: 'The water is perfect today.',
          ),
          InteriorNpc(
            name: 'Toto',
            x: 530,
            y: 680,
            facing: -1,
            shirt: 0xFFF6B26B,
            message: 'I found a shell with a hole in it.',
          ),
        ],
        props: [
          InteriorProp(
            x: 710,
            y: 255,
            w: 180,
            h: 110,
            color: 0xFF4A86E8,
            art: 'beach_lifeguard.png',
            label: 'LIFEGUARD',
            interactLabel: 'Step onto the beach',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 250,
            y: 628,
            w: 160,
            h: 75,
            color: 0xFFE69138,
            art: 'beach_umbrella.png',
            label: 'UMBRELLA',
            interactLabel: 'Rest in the shade',
            message: 'Striped shade and a cool breeze.',
          ),
          InteriorProp(
            x: 1190,
            y: 628,
            w: 160,
            h: 75,
            color: 0xFFA8DADC,
            art: 'beach_shore.png',
            label: 'SHORE',
            interactLabel: 'Watch the waves',
            message: 'Waves fold over each other endlessly.',
          ),
          InteriorProp(
            x: 1180,
            y: 240,
            w: 146,
            h: 160,
            color: 0xFFA8DADC,
            art: 'beach_surf_board.png',
            label: 'SURF BOARD',
            interactLabel: 'Read the surf and tide board',
          ),
          InteriorProp(
            x: 470,
            y: 740,
            w: 170,
            h: 62,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'BEACH BENCH',
            interactLabel: 'Sit on the beach bench',
            townRelax: 'beach',
          ),
          InteriorProp(
            x: 80,
            y: 260,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
          InteriorProp(
            x: 1400,
            y: 700,
            w: 160,
            h: 75,
            color: 0xFFE8A0A8,
            art: 'beach_umbrella.png',
            label: 'UMBRELLA',
            interactLabel: 'Rest under the umbrella',
          ),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 210,
            y: 610,
            w: 200,
            h: 140,
            color: 0xFFE8A0A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 410,
            y: 720,
            w: 260,
            h: 110,
            color: 0xFF9FD8E8,
          ),
        ],
      );

    case 'fishing':
      return const InteriorLayout(
        id: 'fishing',
        title: 'Fishing Area',
        floorColor: 0xFFD9E8D0,
        wallColor: 0xFF6D9EEB,
        trimColor: 0xFF3E6FB0,
        floorStyle: FloorStyle.grass,
        entryMessage: 'Quiet water and bobbing floats.',
        exitMessage: 'You step back outside.',
        // Fishing spot layout: wooden pier centred at the back, tackle
        // box on the left, water on the right, and a boardwalk from the
        // door straight to the pier.
        paths: [
          InteriorPath(
            x: 690,
            y: 390,
            w: 220,
            h: 586,
            color: 0xFFC99A63,
            borderColor: 0xFF8F6A3E,
            style: PathStyle.boardwalk,
          ),
        ],
        npcs: [
          InteriorNpc(
            name: 'Mang Tasyo',
            x: 1040,
            y: 300,
            facing: -1,
            shirt: 0xFF93C47D,
            message: 'Patience is the bait that works best.',
          ),
          InteriorNpc(
            name: 'Jun',
            x: 1090,
            y: 650,
            shirt: 0xFF6D9EEB,
            message: 'Something big is down there. I can feel it.',
          ),
          InteriorNpc(
            name: 'Pepito',
            x: 260,
            y: 495,
            walkToX: 1340,
            walkToY: 495,
            shirt: 0xFFE06666,
            message: 'I caught a fish once. It was this big!',
          ),
        ],
        props: [
          InteriorProp(
            x: 700,
            y: 240,
            w: 200,
            h: 100,
            color: 0xFF8C6239,
            art: 'fishing_pier.png',
            label: 'PIER',
            interactLabel: 'Step onto the pier',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 225,
            y: 618,
            w: 150,
            h: 75,
            color: 0xFF5B5B5B,
            art: 'fishing_tackle.png',
            label: 'TACKLE',
            interactLabel: 'Check the tackle box',
            message: 'Hooks, sinkers, and tangled line.',
          ),
          InteriorProp(
            x: 1225,
            y: 618,
            w: 150,
            h: 75,
            color: 0xFF4A86E8,
            art: 'fishing_water.png',
            label: 'WATER',
            interactLabel: 'Watch the water',
            message: 'Something large just surfaced.',
          ),
          InteriorProp(
            x: 1180,
            y: 240,
            w: 150,
            h: 158,
            color: 0xFFA8DADC,
            art: 'fishing_catch_board.png',
            label: 'CATCH BOARD',
            interactLabel: 'Read the daily catch board',
          ),
          InteriorProp(
            x: 100,
            y: 760,
            w: 170,
            h: 62,
            color: 0xFFC79A6B,
            art: 'plaza_bench.png',
            label: 'PIER BENCH',
            interactLabel: 'Sit on the pier bench',
            townRelax: 'fishing',
          ),
          InteriorProp(
            x: 420,
            y: 240,
            w: 94,
            h: 118,
            color: 0xFF9C6A38,
            art: 'town_vending.png',
            label: 'VENDING',
            interactLabel: 'Use the vending machine',
          ),
          InteriorProp(
            x: 1420,
            y: 700,
            w: 150,
            h: 75,
            color: 0xFF4A86E8,
            art: 'fishing_tackle.png',
            label: 'TACKLE',
            interactLabel: 'Sort the tackle box',
          ),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 70,
            y: 740,
            w: 230,
            h: 100,
            color: 0xFFB98A5E,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 760, y: 300, w: 300, h: 150),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 300,
            y: 680,
            w: 320,
            h: 140,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1300,
            y: 680,
            w: 320,
            h: 140,
          ),
        ],
      );

    case 'hotel':
      return const InteriorLayout(
        id: 'hotel',
        title: 'Hotel',
        floorColor: 0xFFEFE3E8,
        wallColor: 0xFFB39DDB,
        trimColor: 0xFF7E57C2,
        floorStyle: FloorStyle.marble,
        entryMessage: 'A grand lobby with a chandelier.',
        exitMessage: 'You step back outside.',
        // Hotel layout: a grand lobby along the centre with the front desk at
        // the back, the lounge room on the left and the elevator lobby on the
        // right.
        roomLabels: [
          InteriorRoomLabel(text: 'GRAND LOBBY', x: 590, y: 164, w: 420, h: 34),
          InteriorRoomLabel(text: 'LOUNGE', x: 72, y: 164, w: 320, h: 34),
          InteriorRoomLabel(
            text: 'ELEVATOR LOBBY',
            x: 1200,
            y: 164,
            w: 336,
            h: 34,
          ),
        ],
        walls: [
          InteriorWall(x: 440, y: 150, w: 20, h: 510),
          InteriorWall(x: 440, y: 770, w: 20, h: 206),
          InteriorWall(x: 1140, y: 150, w: 20, h: 510),
          InteriorWall(x: 1140, y: 770, w: 20, h: 206),
        ],
        paths: [
          InteriorPath(
            x: 460,
            y: 150,
            w: 680,
            h: 826,
            color: 0x66EBE0EE,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 24,
            y: 150,
            w: 416,
            h: 826,
            color: 0x66F0E2D2,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1160,
            y: 150,
            w: 416,
            h: 826,
            color: 0x66E5DFF0,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 440,
            y: 660,
            w: 20,
            h: 110,
            color: 0x80EBE0EE,
            style: PathStyle.zone,
          ),
          InteriorPath(
            x: 1140,
            y: 660,
            w: 20,
            h: 110,
            color: 0x80EBE0EE,
            style: PathStyle.zone,
          ),
        ],

        npcs: [
          InteriorNpc(
            name: 'Clara',
            x: 1010,
            y: 420,
            facing: -1,
            shirt: 0xFF8E7CC3,
            message: 'Welcome. Check-in is at the front desk.',
          ),
          InteriorNpc(
            name: 'Bellhop Leo',
            x: 560,
            y: 780,
            facing: 1,
            shirt: 0xFFE06666,
            message: 'Let me carry your bags. I insist.',
          ),
          InteriorNpc(
            name: 'Sofia',
            x: 370,
            y: 560,
            facing: -1,
            shirt: 0xFFC27BA0,
            message: 'The lounge has the softest chairs.',
          ),
        ],
        props: [
          InteriorProp(
            x: 700,
            y: 240,
            w: 200,
            h: 100,
            color: 0xFF7E57C2,
            art: 'hotel_frontdesk.png',
            label: 'FRONT DESK',
            interactLabel: 'Step into the lobby',
            opensMenu: true,
            venueScene: true,
          ),
          InteriorProp(
            x: 162,
            y: 420,
            w: 140,
            h: 85,
            color: 0xFFC79A6B,
            art: 'hotel_lounge.png',
            label: 'LOUNGE',
            interactLabel: 'Sit in the lounge',
            message: 'Deep armchairs and quiet jazz.',
          ),
          InteriorProp(
            x: 1298,
            y: 420,
            w: 140,
            h: 85,
            color: 0xFFFFD966,
            art: 'hotel_elevator.png',
            label: 'ELEVATOR',
            interactLabel: 'Ride the elevator',
            message: 'Floors 1 to 12. You stay on 1.',
          ),
          InteriorProp(
            x: 930,
            y: 240,
            w: 136,
            h: 146,
            color: 0xFF7E57C2,
            art: 'hotel_concierge_board.png',
            label: 'CONCIERGE BOARD',
            interactLabel: 'Read the concierge board',
          ),
          InteriorProp(
            x: 60,
            y: 640,
            w: 190,
            h: 110,
            color: 0xFF8E7CC3,
            art: 'town_sofa.png',
            label: 'LOBBY SOFA',
            interactLabel: 'Sit on the lobby sofa',
            townRelax: 'hotel',
          ),
          InteriorProp(
            x: 1180,
            y: 620,
            w: 66,
            h: 98,
            color: 0xFF6FA8DC,
            art: 'town_water_cooler.png',
            label: 'WATER COOLER',
            interactLabel: 'Use the water cooler',
          ),
          InteriorProp(
            x: 1380,
            y: 700,
            w: 80,
            h: 108,
            color: 0xFF6AA84F,
            art: 'town_plant.png',
            label: 'PLANT',
            interactLabel: 'Look at the plant',
          ),
        ],
        windows: [
          InteriorWindow(x: 100, width: 180, curtains: true),
          InteriorWindow(x: 680, width: 180, curtains: true),
          InteriorWindow(x: 1280, width: 180, curtains: true),
        ],
        floorMarks: [
          InteriorFloorMark(
            FloorMarkKind.rug,
            x: 40,
            y: 610,
            w: 230,
            h: 165,
            color: 0xFFB8A8D8,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 800, y: 320, w: 300, h: 160),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 240,
            y: 460,
            w: 300,
            h: 150,
            color: 0x33FFE6A8,
          ),
          InteriorFloorMark(
            FloorMarkKind.lamp,
            x: 1330,
            y: 470,
            w: 260,
            h: 140,
          ),
          InteriorFloorMark(FloorMarkKind.lamp, x: 760, y: 740, w: 300, h: 150),
        ],
      );
  }

  return InteriorLayout(
    id: locationId,
    title: locationId,
    floorColor: 0xFFE8D5B7,
    wallColor: 0xFFAAAAAA,
    trimColor: 0xFF888888,
    entryMessage: 'You step inside.',
    exitMessage: 'You step back out.',
    props: const [
      InteriorProp(
        x: 200,
        y: 220,
        w: 400,
        h: 200,
        color: 0xFFB7B7B7,
        label: 'ROOM',
        interactLabel: 'Look around',
        message: 'An empty room.',
      ),
    ],
  );
}
