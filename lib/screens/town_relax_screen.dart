import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/player/stick_figure.dart';
import '../game/state/game_state.dart';
import '../game/world/interactable.dart' show RelaxSpot;
import '../models/outfit.dart';
import '../models/venue.dart';
import 'relax_scene_screen.dart';
import 'venue_scene_painter.dart';

/// A quiet corner inside any town building (school, café, bank, park, …).
///
/// The backdrop is the building's own hand-painted venue scene, dimmed and
/// framed by a warm vignette. In the foreground the player sits on a seat
/// that fits the room while a cup steams on a side table and soft motes
/// drift past. Happiness ticks up exactly like it does on the home sofa.
class TownRelaxScreen extends ConsumerWidget {
  const TownRelaxScreen({super.key, required this.locationId});

  /// Town location id, e.g. `school`, `bank` or `hotel`.
  final String locationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gs = ref.watch(gameStateProvider);
    final venue = VenueCatalog.forId(locationId) ?? VenueCatalog.park;
    final theme = TownNookTheme.of(locationId);
    final shirt = OutfitCatalog.shirtAt(gs.player.shirtIndex).primary;
    final shorts = OutfitCatalog.shortsAt(gs.player.shortsIndex).primary;
    return RelaxSceneScreen(
      spot: RelaxSpot.town,
      styleOverride: theme.styleFor(venue),
      painterBuilder: (ambient, breath, celebrating) => _TownNookPainter(
        venue: venue,
        theme: theme,
        shirt: shirt,
        shorts: shorts,
        ambient: ambient,
        breath: breath,
        celebrating: celebrating,
      ),
    );
  }
}

/// Which kind of seat the player settles into for a town nook.
enum NookSeat { armchair, bench, booth, pew, sofa, lounger }

/// What drifts through the air of the nook.
enum NookParticleKind { dust, petals, bubbles, stars, leaves }

/// Copy, palette hints and seat art for one building's quiet corner.
class TownNookTheme {
  const TownNookTheme({
    required this.id,
    required this.header,
    required this.tagline,
    required this.leaveLabel,
    required this.icon,
    required this.seat,
    required this.seatColor,
    required this.particles,
    required this.thoughts,
  });

  final String id;
  final String header;
  final String tagline;
  final String leaveLabel;
  final IconData icon;
  final NookSeat seat;
  final Color seatColor;
  final NookParticleKind particles;
  final List<String> thoughts;

  static TownNookTheme of(String locationId) =>
      _all[locationId] ?? _all['park']!;

  /// Builds the [RelaxSceneScreen] panel style from the building's own
  /// venue palette so the UI and the backdrop belong together.
  RelaxSpotStyle styleFor(Venue venue) {
    final background = Color.lerp(venue.background, Colors.black, 0.22)!;
    return RelaxSpotStyle(
      header: header,
      tagline: tagline,
      quietPill: 'A quiet corner',
      settleIn: 'Settle in and let the room slow down…',
      leaveLabel: leaveLabel,
      icon: icon,
      iconGradient: [
        venue.accent,
        Color.lerp(venue.accent, venue.background, 0.5)!,
      ],
      iconTint: venue.accentInk,
      background: background,
      panelBackground: background,
      label: venue.ink,
      subtitle: venue.muted,
      muted: venue.muted.withAlpha(195),
      quote: Color.lerp(venue.ink, venue.accent, 0.25)!,
      faint: venue.muted.withAlpha(150),
      buttonColor: venue.accent,
      barColors: [venue.accent, venue.glow],
      thoughts: thoughts,
    );
  }

  static const Map<String, TownNookTheme> _all = {
    'school': TownNookTheme(
      id: 'school',
      header: 'School · Library corner',
      tagline: 'A quiet page between classes.',
      leaveLabel: 'Leave the library corner',
      icon: Icons.school_rounded,
      seat: NookSeat.armchair,
      seatColor: Color(0xFF6D8DB5),
      particles: NookParticleKind.dust,
      thoughts: [
        'The clock ticks somewhere above the blackboard.',
        'Dust drifts through the library window light.',
        'Chalk dust settles on the empty desks.',
        'The corridor is quiet between classes.',
        'Pages whisper as someone reads two shelves away.',
        'You breathe out and let the school day slow down.',
      ],
    ),
    'plaza': TownNookTheme(
      id: 'plaza',
      header: 'Plaza · Bench by the fountain',
      tagline: 'The square moves softly around you.',
      leaveLabel: 'Leave the plaza bench',
      icon: Icons.location_city_rounded,
      seat: NookSeat.bench,
      seatColor: Color(0xFFB9875A),
      particles: NookParticleKind.petals,
      thoughts: [
        'Water pats softly into the fountain basin.',
        'A vendor calls out over the murmur of the square.',
        'Pigeons strut past your shoes on the pavers.',
        'Petals drift across the afternoon sun.',
        'Somewhere a bicycle bell rings twice.',
        'The plaza is busy, but you have this bench.',
      ],
    ),
    'church': TownNookTheme(
      id: 'church',
      header: 'Church · Quiet pew',
      tagline: 'Stained glass and a gentle hush.',
      leaveLabel: 'Leave the pew',
      icon: Icons.church_rounded,
      seat: NookSeat.pew,
      seatColor: Color(0xFF8B5A2B),
      particles: NookParticleKind.dust,
      thoughts: [
        'Colored light falls across the pews.',
        'A candle flame leans and steadies.',
        'The old wooden beams creak softly.',
        'Dust floats slow in the tall windows.',
        'The hush settles over you like a blanket.',
        'You rest your hands in your lap and breathe.',
      ],
    ),
    'park': TownNookTheme(
      id: 'park',
      header: 'Park · Bench under the trees',
      tagline: 'Green shade and a slow afternoon.',
      leaveLabel: 'Leave the park bench',
      icon: Icons.park_rounded,
      seat: NookSeat.bench,
      seatColor: Color(0xFF9C7A4E),
      particles: NookParticleKind.leaves,
      thoughts: [
        'Leaves rustle overhead in the breeze.',
        'A jogger passes at an easy pace.',
        'The pond catches a square of sky.',
        'Sparrows argue in the low branches.',
        'Someone is flying a kite far away.',
        'The park hums with a slow afternoon.',
      ],
    ),
    'workplace': TownNookTheme(
      id: 'workplace',
      header: 'Café · Cozy corner',
      tagline: 'Steam, soft music, and a warm seat.',
      leaveLabel: 'Leave the café sofa',
      icon: Icons.local_cafe_rounded,
      seat: NookSeat.sofa,
      seatColor: Color(0xFF9C6A38),
      particles: NookParticleKind.dust,
      thoughts: [
        'The espresso machine hisses and settles.',
        'A cup clinks against a saucer near the window.',
        'Soft jazz plays from the counter speaker.',
        'The smell of warm bread fills the corner.',
        'Rain starts, very lightly, on the glass.',
        'You sink a little deeper into the sofa.',
      ],
    ),
    'bank': TownNookTheme(
      id: 'bank',
      header: 'Bank · Lobby armchair',
      tagline: 'The lobby hums at half speed.',
      leaveLabel: 'Leave the lobby armchair',
      icon: Icons.savings_rounded,
      seat: NookSeat.armchair,
      seatColor: Color(0xFF5B6E8C),
      particles: NookParticleKind.dust,
      thoughts: [
        'The queue ticket board ticks over a number.',
        'A pen on a chain taps against the desk.',
        'The ceiling fan turns in slow, wide circles.',
        'Someone counts coins at the teller window.',
        'Marble floors cool the quiet air.',
        'You rest a moment before the next errand.',
      ],
    ),
    'mall': TownNookTheme(
      id: 'mall',
      header: 'Mall · Concourse bench',
      tagline: 'Shoppers drift past like a slow tide.',
      leaveLabel: 'Leave the mall bench',
      icon: Icons.shopping_bag_rounded,
      seat: NookSeat.bench,
      seatColor: Color(0xFFC79A6B),
      particles: NookParticleKind.stars,
      thoughts: [
        'Bags swing past in both directions.',
        'A food court sign glows across the concourse.',
        'The escalator sighs up and down.',
        'A kid laughs somewhere near the toy shop.',
        'The mall music loops for the third time.',
        'You watch the crowd and rest your feet.',
      ],
    ),
    'supermarket': TownNookTheme(
      id: 'supermarket',
      header: 'Supermarket · Staff sofa',
      tagline: 'A short break between aisles.',
      leaveLabel: 'Leave the staff sofa',
      icon: Icons.shopping_basket_rounded,
      seat: NookSeat.sofa,
      seatColor: Color(0xFF6A9A6A),
      particles: NookParticleKind.dust,
      thoughts: [
        'The freezers hum a steady note.',
        'A cart rattles past the end of the aisle.',
        'The checkout scanner beeps twice.',
        'Somewhere a price tag flutters in the fan.',
        'The stockroom door swings shut.',
        'You stretch your legs and take a breath.',
      ],
    ),
    'pizzahut': TownNookTheme(
      id: 'pizzahut',
      header: 'Pizza Hut · Corner booth',
      tagline: 'Warm cheese and red sauce in the air.',
      leaveLabel: 'Leave the booth',
      icon: Icons.local_pizza_rounded,
      seat: NookSeat.booth,
      seatColor: Color(0xFFB45F5F),
      particles: NookParticleKind.dust,
      thoughts: [
        'The oven door claps shut in the kitchen.',
        'A pizza cutter rolls across the counter.',
        'Checkered tiles echo with easy chatter.',
        'The smell of oregano fills the booth.',
        'A family laughs two booths down.',
        'You lean back against the padded bench.',
      ],
    ),
    'hospital': TownNookTheme(
      id: 'hospital',
      header: 'Hospital · Waiting armchair',
      tagline: 'A calm pause in a bright hall.',
      leaveLabel: 'Leave the waiting armchair',
      icon: Icons.local_hospital_rounded,
      seat: NookSeat.armchair,
      seatColor: Color(0xFF6FA8A0),
      particles: NookParticleKind.dust,
      thoughts: [
        'The intercom calls a number softly.',
        'Clean floors shine under the white lights.',
        'A nurse walks past with a clipboard.',
        'The waiting room clock keeps gentle time.',
        'Someone flips a magazine page.',
        'You rest your shoulders and breathe out.',
      ],
    ),
    'restaurant': TownNookTheme(
      id: 'restaurant',
      header: 'Restaurant · Lounge sofa',
      tagline: 'Low lights and the smell of garlic.',
      leaveLabel: 'Leave the lounge sofa',
      icon: Icons.restaurant_rounded,
      seat: NookSeat.sofa,
      seatColor: Color(0xFF8C5A3C),
      particles: NookParticleKind.dust,
      thoughts: [
        'Garlic sizzles in a pan somewhere back.',
        'Glasses clink at a table near the window.',
        'A candle flickers on the counter.',
        'The kitchen pass bell rings once.',
        'Warm wooden floors creak under a waiter.',
        'You settle back and let the evening drift.',
      ],
    ),
    'laundry': TownNookTheme(
      id: 'laundry',
      header: 'Laundry · Waiting sofa',
      tagline: 'Dryers hum a steady song.',
      leaveLabel: 'Leave the laundry sofa',
      icon: Icons.local_laundry_service_rounded,
      seat: NookSeat.sofa,
      seatColor: Color(0xFF6E93A8),
      particles: NookParticleKind.bubbles,
      thoughts: [
        'Washers slosh in a slow rhythm.',
        'A dryer door clicks and starts to spin.',
        'Clean cotton and warm air fill the room.',
        'A lone sock waits on the folding table.',
        'Bubbles drift up from the wash room.',
        'You listen to the hum and relax.',
      ],
    ),
    'police': TownNookTheme(
      id: 'police',
      header: 'Police station · Waiting sofa',
      tagline: 'The front desk is oddly peaceful.',
      leaveLabel: 'Leave the waiting sofa',
      icon: Icons.local_police_rounded,
      seat: NookSeat.bench,
      seatColor: Color(0xFF5F7A99),
      particles: NookParticleKind.dust,
      thoughts: [
        'A radio crackles softly at the front desk.',
        'The notice board rustles in the draft.',
        'Fluorescent lights hum above the tiles.',
        'A phone rings twice and stops.',
        'The holding cells stay quiet and empty.',
        'You take a calm minute on the bench.',
      ],
    ),
    'computer': TownNookTheme(
      id: 'computer',
      header: 'Computer shop · Break corner',
      tagline: 'Fans hum and keyboards click.',
      leaveLabel: 'Leave the break corner',
      icon: Icons.computer_rounded,
      seat: NookSeat.armchair,
      seatColor: Color(0xFF4A5D7A),
      particles: NookParticleKind.stars,
      thoughts: [
        'A row of monitors glows blue and white.',
        'Keyboards clatter in the PC rooms.',
        'A cooling fan whirs a steady note.',
        'Someone cheers at a LAN match.',
        'RGB lights cycle slowly behind you.',
        'You stretch and let your eyes rest.',
      ],
    ),
    'amusement': TownNookTheme(
      id: 'amusement',
      header: 'Amusement park · Rest bench',
      tagline: 'Lanterns glow and the coaster rumbles.',
      leaveLabel: 'Leave the rest bench',
      icon: Icons.attractions_rounded,
      seat: NookSeat.bench,
      seatColor: Color(0xFF8E5E9E),
      particles: NookParticleKind.stars,
      thoughts: [
        'The ferris wheel turns against the sky.',
        'A cheer rises from the coaster drop.',
        'Midway lights blink in every color.',
        'Somewhere cotton candy is spinning.',
        'Calliope music drifts past the stalls.',
        'You rest your feet while the park spins on.',
      ],
    ),
    'beach': TownNookTheme(
      id: 'beach',
      header: 'Beach · Shore bench',
      tagline: 'Salt air and a slow tide.',
      leaveLabel: 'Leave the shore bench',
      icon: Icons.beach_access_rounded,
      seat: NookSeat.lounger,
      seatColor: Color(0xFF3E9CB8),
      particles: NookParticleKind.bubbles,
      thoughts: [
        'Waves fold over each other on the sand.',
        'Gulls drift high over the water.',
        'Salt air fills your lungs.',
        'An umbrella flaps gently in the breeze.',
        'The tide pulls back with a soft hiss.',
        'You close your eyes and listen to the sea.',
      ],
    ),
    'fishing': TownNookTheme(
      id: 'fishing',
      header: 'Fishing pier · Dock bench',
      tagline: 'Water laps at the wooden posts.',
      leaveLabel: 'Leave the dock bench',
      icon: Icons.waves_rounded,
      seat: NookSeat.bench,
      seatColor: Color(0xFF8B6A4A),
      particles: NookParticleKind.bubbles,
      thoughts: [
        'Water laps softly against the pilings.',
        'A bobber floats far out on the swell.',
        'Rope creaks as the pier shifts.',
        'A gull lands on the tackle box.',
        'Something silver turns below the surface.',
        'You breathe the salt air and rest.',
      ],
    ),
    'hotel': TownNookTheme(
      id: 'hotel',
      header: 'Hotel · Lobby armchair',
      tagline: 'Soft music and a quiet chandelier.',
      leaveLabel: 'Leave the lobby armchair',
      icon: Icons.hotel_rounded,
      seat: NookSeat.armchair,
      seatColor: Color(0xFF8E7CC3),
      particles: NookParticleKind.stars,
      thoughts: [
        'The chandelier glitters high above.',
        'A suitcase rolls past on marble tiles.',
        'Quiet piano music drifts from the lounge.',
        'The elevator dings on a far floor.',
        'Fresh flowers scent the lobby air.',
        'You sink into the armchair and unwind.',
      ],
    ),
  };
}

const double _designW = 1000;
const double _designH = 600;

class _NookParticle {
  const _NookParticle({
    required this.x,
    required this.phase,
    required this.speed,
    required this.size,
    required this.spin,
  });

  final double x;
  final double phase;
  final double speed;
  final double size;
  final double spin;
}

List<_NookParticle> _buildParticles(int seed, int count) {
  final r = math.Random(seed);
  return List.generate(
    count,
    (_) => _NookParticle(
      x: r.nextDouble() * _designW,
      phase: r.nextDouble(),
      speed: 0.25 + r.nextDouble() * 0.65,
      size: 3.0 + r.nextDouble() * 5.0,
      spin: (r.nextDouble() - 0.5) * 2,
    ),
  );
}

class _TownNookPainter extends CustomPainter {
  _TownNookPainter({
    required this.venue,
    required this.theme,
    required this.shirt,
    required this.shorts,
    required this.ambient,
    required this.breath,
    required this.celebrating,
  });

  final Venue venue;
  final TownNookTheme theme;
  final Color shirt;
  final Color shorts;
  final double ambient;
  final double breath;
  final bool celebrating;

  /// Live venue backdrop, painted full-screen behind the nook.
  late final VenueScenePainter _venuePainter = VenueScenePainter(
    venue: venue,
    ambient: ambient,
    reaction: 0,
  );

  @override
  void paint(Canvas canvas, Size size) {
    _venuePainter.paint(canvas, size);

    // Ground the foreground with a soft gradient along the bottom edge.
    final ground = Rect.fromLTWH(
      0,
      size.height * 0.52,
      size.width,
      size.height * 0.48,
    );
    canvas.drawRect(
      ground,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF0A0705).withAlpha(0),
            const Color(0xFF0A0705).withAlpha(120),
            const Color(0xFF0A0705).withAlpha(205),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(ground),
    );

    final scale = math.min(size.width / _designW, size.height / _designH);
    final dx = (size.width - _designW * scale) / 2;
    final dy = (size.height - _designH * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    final particles = _buildParticles(
      theme.id.hashCode & 0x7fffffff,
      theme.particles == NookParticleKind.stars ? 22 : 28,
    );

    _paintParticles(canvas, particles);
    _paintRug(canvas);
    _paintSeat(canvas);
    _paintSideTable(canvas);
    _paintFigure(canvas);
    _paintGlows(canvas);

    canvas.restore();

    _paintVignette(canvas, size);
  }

  // --- Foreground nook ---------------------------------------------------

  void _paintRug(Canvas canvas) {
    final rug = Rect.fromCenter(
      center: const Offset(430, 556),
      width: 380,
      height: 70,
    );
    canvas.drawOval(rug, Paint()..color = const Color(0xAA0B0705));
    canvas.drawOval(
      rug.deflate(6),
      Paint()
        ..color = Color.lerp(
          theme.seatColor,
          Colors.white,
          0.18,
        )!.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _paintSeat(Canvas canvas) {
    final base = theme.seatColor;
    final dark = Color.lerp(base, Colors.black, 0.32)!;
    final light = Color.lerp(base, Colors.white, 0.2)!;
    final outline = Paint()
      ..color = Color.lerp(base, Colors.black, 0.55)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    switch (theme.seat) {
      case NookSeat.armchair:
        _rrect(canvas, const Rect.fromLTWH(330, 372, 200, 148), 26, dark);
        _rrect(canvas, const Rect.fromLTWH(346, 388, 168, 122), 20, base);
        _rrect(canvas, const Rect.fromLTWH(306, 450, 46, 114), 16, dark);
        _rrect(canvas, const Rect.fromLTWH(508, 450, 46, 114), 16, dark);
        _rrect(canvas, const Rect.fromLTWH(342, 486, 176, 74), 14, light);
        _rrect(
          canvas,
          const Rect.fromLTWH(306, 450, 46, 114),
          16,
          Colors.transparent,
          outline,
        );
        _rrect(
          canvas,
          const Rect.fromLTWH(508, 450, 46, 114),
          16,
          Colors.transparent,
          outline,
        );
      case NookSeat.bench:
        for (var i = 0; i < 3; i++) {
          _rrect(canvas, Rect.fromLTWH(314, 404 + i * 34, 232, 24), 8, dark);
        }
        _rrect(canvas, const Rect.fromLTWH(300, 486, 260, 34), 10, base);
        _rrect(
          canvas,
          const Rect.fromLTWH(300, 486, 260, 34),
          10,
          Colors.transparent,
          outline,
        );
        _rrect(canvas, const Rect.fromLTWH(318, 520, 16, 56), 5, dark);
        _rrect(canvas, const Rect.fromLTWH(526, 520, 16, 56), 5, dark);
      case NookSeat.booth:
        _rrect(canvas, const Rect.fromLTWH(322, 344, 216, 164), 22, dark);
        _rrect(canvas, const Rect.fromLTWH(336, 358, 188, 136), 18, base);
        for (final p in const [
          Offset(384, 404),
          Offset(476, 404),
          Offset(430, 446),
        ]) {
          canvas.drawCircle(p, 5, Paint()..color = light.withAlpha(150));
        }
        _rrect(canvas, const Rect.fromLTWH(318, 496, 224, 38), 12, light);
        _rrect(
          canvas,
          const Rect.fromLTWH(318, 496, 224, 38),
          12,
          Colors.transparent,
          outline,
        );
        _rrect(canvas, const Rect.fromLTWH(330, 534, 200, 36), 6, dark);
      case NookSeat.pew:
        _rrect(canvas, const Rect.fromLTWH(332, 398, 196, 142), 6, dark);
        _rrect(canvas, const Rect.fromLTWH(344, 410, 172, 118), 4, base);
        _rrect(canvas, const Rect.fromLTWH(300, 372, 30, 198), 10, dark);
        _rrect(canvas, const Rect.fromLTWH(530, 372, 30, 198), 10, dark);
        _rrect(canvas, const Rect.fromLTWH(318, 486, 224, 34), 8, light);
        _rrect(canvas, const Rect.fromLTWH(318, 520, 224, 50), 6, dark);
        canvas.drawRect(
          const Rect.fromLTWH(348, 430, 164, 3),
          Paint()..color = light.withAlpha(120),
        );
      case NookSeat.sofa:
        _rrect(canvas, const Rect.fromLTWH(292, 378, 276, 148), 28, dark);
        _rrect(canvas, const Rect.fromLTWH(310, 394, 240, 120), 22, base);
        _rrect(canvas, const Rect.fromLTWH(268, 452, 44, 112), 16, dark);
        _rrect(canvas, const Rect.fromLTWH(548, 452, 44, 112), 16, dark);
        _rrect(canvas, const Rect.fromLTWH(306, 486, 248, 74), 14, light);
        canvas.drawLine(
          const Offset(430, 392),
          const Offset(430, 480),
          Paint()
            ..color = Colors.black.withAlpha(70)
            ..strokeWidth = 3,
        );
        _rrect(
          canvas,
          const Rect.fromLTWH(268, 452, 44, 112),
          16,
          Colors.transparent,
          outline,
        );
        _rrect(
          canvas,
          const Rect.fromLTWH(548, 452, 44, 112),
          16,
          Colors.transparent,
          outline,
        );
      case NookSeat.lounger:
        _rrect(canvas, const Rect.fromLTWH(300, 508, 280, 30), 12, dark);
        _rrect(canvas, const Rect.fromLTWH(312, 478, 256, 38), 12, light);
        _rrect(canvas, const Rect.fromLTWH(330, 398, 110, 100), 16, base);
        _rrect(canvas, const Rect.fromLTWH(390, 478, 160, 28), 10, base);
        _rrect(canvas, const Rect.fromLTWH(318, 538, 14, 36), 5, dark);
        _rrect(canvas, const Rect.fromLTWH(550, 538, 14, 36), 5, dark);
    }
  }

  void _rrect(
    Canvas canvas,
    Rect rect,
    double radius,
    Color color, [
    Paint? stroke,
  ]) {
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    if (stroke == null) {
      canvas.drawRRect(rr, Paint()..color = color);
    } else {
      canvas.drawRRect(rr, stroke);
    }
  }

  void _paintSideTable(Canvas canvas) {
    // Small round table to the right of the seat.
    final wood = Color.lerp(theme.seatColor, Colors.black, 0.45)!;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(650, 566), width: 74, height: 16),
      Paint()..color = wood,
    );
    canvas.drawRect(
      const Rect.fromLTWH(646, 470, 8, 96),
      Paint()..color = wood,
    );
    _rrect(canvas, const Rect.fromLTWH(608, 460, 84, 14), 7, wood);
    _rrect(
      canvas,
      const Rect.fromLTWH(608, 460, 84, 14),
      7,
      Colors.transparent,
      Paint()
        ..color = Color.lerp(theme.seatColor, Colors.white, 0.25)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Steaming mug on the table.
    _rrect(
      canvas,
      const Rect.fromLTWH(636, 428, 32, 34),
      7,
      const Color(0xFFF4EDE0),
    );
    _rrect(
      canvas,
      const Rect.fromLTWH(636, 428, 32, 34),
      7,
      Colors.transparent,
      Paint()
        ..color = const Color(0xFF4A3A2C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawArc(
      const Rect.fromLTWH(662, 434, 16, 18),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFFF4EDE0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Two wisps of steam, breathing with the scene.
    for (var i = 0; i < 2; i++) {
      final lift = (breath * 10 + i * 9) % 18;
      final alpha = (150 * (1 - lift / 18)).round().clamp(0, 255);
      final x = 646.0 + i * 12;
      canvas.drawPath(
        Path()
          ..moveTo(x, 420 - lift)
          ..quadraticBezierTo(x + 7, 410 - lift, x, 400 - lift),
        Paint()
          ..color = const Color(0xFFF4EDE0).withAlpha(alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintFigure(Canvas canvas) {
    const centerX = 430.0;
    const bottomY = 568.0;
    const figureW = 150.0;
    const figureH = 240.0;
    canvas.save();
    canvas.translate(centerX - figureW / 2, bottomY - figureH);
    drawStickFigure(
      canvas,
      width: figureW,
      height: figureH,
      phase: 0,
      stride: 0,
      facing: 1,
      idle: breath * math.pi * 2,
      shirt: shirt,
      shorts: shorts,
      jacket: kPlayerJacketColor,
      hoodie: const Color(0xFFF4EFE6),
      variant: 0,
      sitting: true,
      shadow: false,
    );
    canvas.restore();
  }

  void _paintGlows(Canvas canvas) {
    final pulse = 0.75 + 0.25 * math.sin(breath * math.pi);
    _radial(
      canvas,
      const Offset(430, 420),
      190,
      const Color(0xFFFFE3B0),
      (26 * pulse).round(),
    );
    if (celebrating) {
      _radial(canvas, const Offset(430, 420), 360, const Color(0xFFFFD27A), 54);
    }
  }

  void _radial(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    int alpha,
  ) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withAlpha(alpha), color.withAlpha(0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  // --- Atmosphere --------------------------------------------------------

  List<Color> get _particleColors {
    switch (theme.particles) {
      case NookParticleKind.dust:
        return const [Color(0xFFFFE3B0), Color(0xFFFFD27A), Color(0xFFF4E3C0)];
      case NookParticleKind.petals:
        return const [Color(0xFFFFC2CE), Color(0xFFFFE0B8), Color(0xFFD7E8AE)];
      case NookParticleKind.bubbles:
        return const [Color(0xFFB8E6F2), Color(0xFFFFFFFF), Color(0xFF9FD8CC)];
      case NookParticleKind.stars:
        return const [Color(0xFFFFE27A), Color(0xFFFF9BD1), Color(0xFF9FD8FF)];
      case NookParticleKind.leaves:
        return const [Color(0xFFB7D69B), Color(0xFFE3C98B), Color(0xFF8CB877)];
    }
  }

  void _paintParticles(Canvas canvas, List<_NookParticle> particles) {
    final colors = _particleColors;
    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      final t = (p.phase + ambient * p.speed) % 1.0;
      final y = 548 - t * 500;
      final sway = math.sin((ambient * 2 + p.phase) * math.pi * 2) * 16;
      final alpha = (math.sin(t * math.pi) * (celebrating ? 200 : 120))
          .clamp(0, 255)
          .round();
      if (alpha <= 3) continue;
      final color = colors[i % colors.length].withAlpha(alpha);
      final center = Offset(p.x + sway, y);
      final paint = Paint()..color = color;
      switch (theme.particles) {
        case NookParticleKind.dust:
          canvas.drawCircle(center, p.size * 0.45, paint);
        case NookParticleKind.petals:
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(p.spin * ambient * math.pi * 2 + p.phase * 6);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.7,
              height: p.size * 0.85,
            ),
            paint,
          );
          canvas.restore();
        case NookParticleKind.bubbles:
          canvas.drawCircle(
            center,
            p.size * 0.55,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
          canvas.drawCircle(
            Offset(center.dx - p.size * 0.18, center.dy - p.size * 0.18),
            p.size * 0.12,
            paint,
          );
        case NookParticleKind.stars:
          canvas.drawPath(_starPath(center, p.size * 0.9), paint);
        case NookParticleKind.leaves:
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(p.spin * ambient * math.pi * 2);
          canvas.drawPath(
            Path()
              ..moveTo(0, -p.size)
              ..quadraticBezierTo(p.size, 0, 0, p.size)
              ..quadraticBezierTo(-p.size, 0, 0, -p.size)
              ..close(),
            paint,
          );
          canvas.restore();
      }
    }
  }

  Path _starPath(Offset center, double s) {
    return Path()
      ..moveTo(center.dx, center.dy - s)
      ..quadraticBezierTo(
        center.dx + s * 0.2,
        center.dy - s * 0.2,
        center.dx + s,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + s * 0.2,
        center.dy + s * 0.2,
        center.dx,
        center.dy + s,
      )
      ..quadraticBezierTo(
        center.dx - s * 0.2,
        center.dy + s * 0.2,
        center.dx - s,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - s * 0.2,
        center.dy - s * 0.2,
        center.dx,
        center.dy - s,
      )
      ..close();
  }

  void _paintVignette(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.1, -0.05),
          radius: 1.05,
          colors: [Colors.transparent, Color(0xB30B0704)],
          stops: [0.55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_TownNookPainter oldDelegate) =>
      oldDelegate.venue.id != venue.id ||
      oldDelegate.theme.id != theme.id ||
      oldDelegate.shirt != shirt ||
      oldDelegate.shorts != shorts ||
      oldDelegate.ambient != ambient ||
      oldDelegate.breath != breath ||
      oldDelegate.celebrating != celebrating;
}
