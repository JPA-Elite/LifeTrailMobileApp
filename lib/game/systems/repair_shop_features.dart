import 'package:flutter/material.dart';

import '../../models/prop_features.dart';
import '../../models/venue.dart';
import '../state/game_state.dart';
import 'venue_system.dart';

/// One repair order pinned to the shop job board.
class RepairOrder {
  const RepairOrder({
    required this.title,
    required this.customer,
    required this.detail,
    required this.pay,
    required this.minutes,
    required this.energy,
    required this.icon,
    required this.blurb,
  });

  final String title;
  final String customer;
  final String detail;
  final int pay;
  final int minutes;

  /// Energy the job costs (stored as a positive number).
  final int energy;
  final IconData icon;
  final String blurb;
}

/// State-aware scenes for the repair shop's creative props.
///
/// The static ones (workbench, cat, bell wall) live in
/// [PropFeatureCatalog]. These need live game state: the day's orders, the
/// clock, progress tallies and the tip jar. Each one still opens in the
/// normal [VenueSceneScreen], so costs, time and rewards go through
/// [applyVenueAction].
class RepairShopFeatures {
  const RepairShopFeatures._();

  static const String venueId = 'repair';

  // --- Job board -----------------------------------------------------------

  /// Eight reusable repair orders. Three are pinned up each day.
  static const List<RepairOrder> orderPool = [
    RepairOrder(
      title: 'Squeaky brakes',
      customer: 'Mrs. Cruz',
      detail: 'City bike — new brake pads',
      pay: 35,
      minutes: 25,
      energy: 6,
      icon: Icons.directions_bike_rounded,
      blurb: 'You fit fresh brake pads and silence the squeal. +₱35.',
    ),
    RepairOrder(
      title: 'Flat rear tire',
      customer: 'Tito Ben',
      detail: 'Delivery trike — tube patch',
      pay: 30,
      minutes: 20,
      energy: 5,
      icon: Icons.tire_repair_rounded,
      blurb: 'You find the leak, rough the tube and seal it. +₱30.',
    ),
    RepairOrder(
      title: 'Loose chain',
      customer: 'Ate Lorna',
      detail: 'Foldable bike — chain re-seat',
      pay: 25,
      minutes: 15,
      energy: 4,
      icon: Icons.link_rounded,
      blurb: 'The chain clicks back onto the ring. You wipe your hands. +₱25.',
    ),
    RepairOrder(
      title: 'Wobbly wheel',
      customer: 'Kuya Jun',
      detail: 'Mountain bike — spoke true',
      pay: 40,
      minutes: 30,
      energy: 7,
      icon: Icons.settings_rounded,
      blurb:
          'A quarter turn here, a quarter turn there. The wheel spins true. +₱40.',
    ),
    RepairOrder(
      title: 'Stiff gear shift',
      customer: 'Mang Tonyo',
      detail: 'Commuter bike — cable oil',
      pay: 35,
      minutes: 25,
      energy: 5,
      icon: Icons.tune_rounded,
      blurb: 'A drop of oil and the gears click through every speed. +₱35.',
    ),
    RepairOrder(
      title: 'Slipping seat post',
      customer: 'Ms. Reyes',
      detail: 'Road bike — clamp tighten',
      pay: 20,
      minutes: 10,
      energy: 3,
      icon: Icons.build_rounded,
      blurb: 'You tighten the clamp until the saddle holds firm. +₱20.',
    ),
    RepairOrder(
      title: 'Rusty chain',
      customer: 'Dodong',
      detail: 'Old BMX — clean and oil',
      pay: 30,
      minutes: 20,
      energy: 6,
      icon: Icons.cleaning_services_rounded,
      blurb: 'The rust scrubs away and the chain runs quiet. +₱30.',
    ),
    RepairOrder(
      title: 'Bent kickstand',
      customer: 'Coach Mila',
      detail: 'Kids bike — straighten stand',
      pay: 20,
      minutes: 10,
      energy: 3,
      icon: Icons.handyman_rounded,
      blurb:
          'You bend the kickstand back until the small bike stands proud. +₱20.',
    ),
  ];

  /// How many orders are pinned to the board each day.
  static const int ordersPerDay = 3;

  /// The orders pinned to the board on [day]. Picks three distinct orders,
  /// and the set changes as the days pass.
  static List<RepairOrder> ordersForDay(int day) {
    final n = orderPool.length;
    final start = ((day - 1) * 3) % n;
    return [
      for (var i = 0; i < ordersPerDay; i++) orderPool[(start + i * 2) % n],
    ];
  }

  // --- Tip jar -------------------------------------------------------------

  /// Tip money the jar earns from each finished job or favor.
  static const int tipPerJob = 5;

  static int tipsToday(GameState gs) {
    if (gs.flags['repair_tips_day'] != gs.time.day) return 0;
    return (gs.flags['repair_tips_total'] ?? 0) * tipPerJob;
  }

  // --- Parts phone ---------------------------------------------------------

  static const int partOrderCost = 25;
  static const String partOrderDayFlag = 'repair_part_order_day';

  // --- Radio ---------------------------------------------------------------

  static const List<(String, String)> stations = [
    (
      'DWKR Oldies 104',
      'An old love song crackles through the speaker. The mechanic hums along.',
    ),
    (
      'DZ-Ride',
      'A caller wins a helmet and screams with joy. The radio speaker buzzes.',
    ),
    (
      'Radio Reposo',
      'The announcer reads the weather: sunny, with a light breeze by noon.',
    ),
    (
      'Bayan Beats',
      'A fast pop song makes a wrench tap against the bench in time.',
    ),
    ('Lamplight Jazz', 'A slow saxophone tune drifts over the oil and rubber.'),
    (
      'Radyo Kalsada',
      'A traffic report says the plaza is busy and the roads are clear.',
    ),
  ];

  /// The station playing right now: it changes with the hour and the day.
  static (String, String) stationNow(GameState gs) {
    final idx = (gs.time.day * 5 + gs.time.hour) % stations.length;
    return stations[idx];
  }

  // --- Chalkboard ----------------------------------------------------------

  /// The five chalk parts that appear on the apprentice board.
  static const List<String> chalkParts = [
    'wheels',
    'frame',
    'handlebars',
    'chain',
    'bell',
  ];

  /// Builds the live venue for [featureKey], or null for any other prop.
  static Venue? venueFor(GameState gs, String locationId, String featureKey) {
    if (locationId != venueId) return null;
    switch (featureKey) {
      case 'repair_job_board.png':
        return _jobBoard(gs);
      case 'repair_chalkboard.png':
        return _chalkboard(gs);
      case 'repair_radio.png':
        return _radio(gs);
      case 'repair_phone.png':
        return _phone(gs);
      case 'repair_tip_jar.png':
        return _tipJar(gs);
      case 'repair_wrench.png':
        return _looseWrench(gs);
      default:
        return null;
    }
  }

  static Venue _make({
    required String title,
    required String tagline,
    required String intro,
    required IconData icon,
    required List<VenueAction> actions,
  }) {
    final base = VenueCatalog.forId(venueId)!;
    return Venue(
      id: base.id,
      title: title,
      subtitle: 'Fix-It Repair',
      tagline: tagline,
      intro: intro,
      icon: icon,
      scene: base.scene,
      background: base.background,
      panel: base.panel,
      accent: base.accent,
      glow: base.glow,
      ink: base.ink,
      muted: base.muted,
      accentInk: base.accentInk,
      actions: actions,
    );
  }

  static Venue _jobBoard(GameState gs) {
    final orders = ordersForDay(gs.time.day);
    final doneCount = [
      for (var i = 0; i < orders.length; i++)
        if (gs.flags[venueDailyFlagKey(venueId, 'job_$i')] == gs.time.day) 1,
    ].length;
    final allDone = doneCount >= orders.length;
    final intro = allDone
        ? 'Every order for today is signed off. New orders arrive tomorrow '
              'morning.'
        : 'The board for Day ${gs.time.day} holds ${orders.length} repair '
              'orders. You have finished $doneCount of them.';
    return _make(
      title: 'Job Board',
      tagline: "Today's repair orders, pinned and waiting.",
      intro: intro,
      icon: Icons.assignment_rounded,
      actions: [
        for (var i = 0; i < orders.length; i++) _jobAction(orders[i], i),
      ],
    );
  }

  static VenueAction _jobAction(RepairOrder order, int index) {
    return VenueAction(
      id: 'job_$index',
      label: 'Fix: ${order.title}',
      detail: '${order.customer} · ${order.detail}',
      blurb: '${order.blurb} Order signed off.',
      icon: order.icon,
      minutes: order.minutes,
      energyDelta: -order.energy,
      moneyGain: order.pay,
      oncePerDay: true,
      onceMessage: 'You already finished that order today.',
      incrementFlag: 'repair_fixed_total',
      dailyCounter: 'repair_tips',
    );
  }

  static Venue _chalkboard(GameState gs) {
    final marks = gs.flags['repair_chalk_marks'] ?? 0;
    final fixed = gs.flags['repair_fixed_total'] ?? 0;
    final complete = marks >= chalkParts.length;
    final drawn = marks.clamp(0, chalkParts.length);
    final String intro;
    if (complete) {
      intro =
          'The whole bike is on the board now: wheels, frame, handlebars, '
          'chain and bell. The tally beside it reads: $fixed repairs signed '
          'off by you.';
    } else if (drawn == 0) {
      intro =
          'A fresh chalk outline of a bicycle waits on the apprentice board. '
          'The tally below reads: $fixed repairs signed off by you.';
    } else {
      intro =
          'The board shows the ${chalkParts.take(drawn).join(', ')} in neat '
          'chalk. The tally below reads: $fixed repairs signed off by you.';
    }
    final actions = <VenueAction>[
      if (!complete)
        VenueAction(
          id: 'chalk_draw',
          label: 'Draw the ${chalkParts[drawn]} in chalk',
          detail: 'Part ${drawn + 1} of ${chalkParts.length} on the diagram.',
          blurb:
              'You sketch the ${chalkParts[drawn]} with careful chalk lines. '
              'Intelligence +1.',
          icon: Icons.draw_rounded,
          minutes: 5,
          energyDelta: -1,
          intelligence: 1,
          oncePerDay: true,
          onceMessage: 'The chalk is down for today. Come back tomorrow.',
          incrementFlag: 'repair_chalk_marks',
        )
      else
        VenueAction(
          id: 'chalk_show',
          label: 'Show the finished diagram to Boss Rudy',
          detail: 'He nods once. That is high praise.',
          blurb:
              'Boss Rudy studies the chalk bike and almost smiles. '
              'Mood +1, Charm +1.',
          icon: Icons.star_rounded,
          minutes: 5,
          happiness: 1,
          charm: 1,
          oncePerDay: true,
          onceMessage: 'You already showed him today. The board will keep.',
        ),
      const VenueAction(
        id: 'chalk_study',
        label: 'Study the chalk diagram',
        detail: 'Every line has a reason.',
        blurb: 'You trace the lines with your eyes and remember them.',
        icon: Icons.visibility_rounded,
        minutes: 2,
      ),
    ];
    return _make(
      title: 'Apprentice Chalkboard',
      tagline: 'Chalk dust and half a bicycle.',
      intro: intro,
      icon: Icons.design_services_rounded,
      actions: actions,
    );
  }

  static Venue _radio(GameState gs) {
    final station = stationNow(gs);
    return _make(
      title: 'Shop Radio',
      tagline: 'Oldies, weather, and a little static.',
      intro:
          'An old radio sits on a crate with its dial lit amber. '
          '${station.$1} is playing: ${station.$2}',
      icon: Icons.radio_rounded,
      actions: [
        VenueAction(
          id: 'radio_listen',
          label: 'Listen to ${station.$1}',
          detail: 'One song before the next job.',
          blurb: 'You tap your foot while the radio plays. Mood +1.',
          icon: Icons.music_note_rounded,
          minutes: 10,
          happiness: 1,
          oncePerDay: true,
          onceMessage: 'You have listened enough today. Come back tomorrow.',
        ),
        const VenueAction(
          id: 'radio_wait',
          label: 'Wait while the mechanic works',
          detail: 'Oldies on the radio, oil in the air.',
          blurb: 'You listen to three songs and a weather report. Energy +5.',
          icon: Icons.radio_rounded,
          minutes: 20,
          energyDelta: 5,
          happiness: 1,
        ),
      ],
    );
  }

  static Venue _phone(GameState gs) {
    final orderDay = gs.flags[partOrderDayFlag] ?? 0;
    final orderedToday = orderDay == gs.time.day;
    final ready = orderDay > 0 && orderDay < gs.time.day;

    if (orderedToday) {
      return _make(
        title: 'Parts Phone',
        tagline: 'An old phone with a sticky dial.',
        intro:
            'You already ordered a part today. The supplier said it arrives '
            'first thing tomorrow morning.',
        icon: Icons.phone_rounded,
        actions: const [
          VenueAction(
            id: 'phone_wait',
            label: 'Call the supplier again',
            detail: 'Maybe it is on the truck already.',
            blurb: 'The supplier laughs. “Tomorrow morning, I promise.”',
            icon: Icons.phone_in_talk_rounded,
            minutes: 5,
          ),
        ],
      );
    }

    if (ready) {
      return _make(
        title: 'Parts Phone',
        tagline: 'An old phone with a sticky dial.',
        intro:
            'A small parcel sits by the phone with your name on it. The part '
            'you ordered has arrived.',
        icon: Icons.phone_in_talk_rounded,
        actions: const [
          VenueAction(
            id: 'phone_collect',
            label: 'Collect the ordered part',
            detail:
                'The shop marks ₱$repairPartsDiscount off your next bike '
                'repair.',
            blurb:
                'You sign the pad and pocket the part. '
                '₱$repairPartsDiscount is marked off your next bike repair.',
            icon: Icons.local_shipping_rounded,
            minutes: 5,
            oncePerDay: true,
            onceMessage: 'You already collected the parcel today.',
            setFlag: 'repair_parts_discount',
            clearFlag: partOrderDayFlag,
          ),
        ],
      );
    }

    return _make(
      title: 'Parts Phone',
      tagline: 'An old phone with a sticky dial.',
      intro:
          'An old rotary phone sits on a small stand by the counter. The '
          'supplier answers on the second ring. Order one part today, collect '
          'it tomorrow.',
      icon: Icons.phone_in_talk_rounded,
      actions: const [
        VenueAction(
          id: 'phone_order',
          label: 'Order a brake cable (₱$partOrderCost)',
          detail: 'The supplier delivers first thing tomorrow.',
          blurb:
              'You place the order and write it on the pad. '
              'It arrives tomorrow morning.',
          icon: Icons.shopping_cart_checkout_rounded,
          moneyCost: partOrderCost,
          minutes: 10,
          oncePerDay: true,
          onceMessage: 'You already placed today\'s order.',
          stampDayFlag: partOrderDayFlag,
        ),
      ],
    );
  }

  static Venue _tipJar(GameState gs) {
    final tips = tipsToday(gs);
    final jobs = tips ~/ tipPerJob;
    final takenToday = gs.flags['repair_tips_taken_day'] == gs.time.day;

    if (takenToday) {
      return _make(
        title: 'Tip Jar',
        tagline: 'A clear jar beside the counter.',
        intro:
            'The tip jar is empty for today. Fresh tips start with the next '
            'job you finish.',
        icon: Icons.savings_outlined,
        actions: const [
          VenueAction(
            id: 'tip_tap',
            label: 'Tap the empty jar',
            detail: 'Just to be sure.',
            blurb: 'Only a little dust inside. You leave it on the counter.',
            icon: Icons.savings_outlined,
            minutes: 1,
          ),
        ],
      );
    }

    if (tips > 0) {
      return _make(
        title: 'Tip Jar',
        tagline: 'A clear jar beside the counter.',
        intro:
            'Today the jar holds ₱$tips in coins from $jobs finished '
            '${jobs == 1 ? 'job and favor' : 'jobs and favors'}.',
        icon: Icons.savings_rounded,
        actions: [
          VenueAction(
            id: 'tip_take',
            label: 'Take today\'s tips (₱$tips)',
            detail: 'Your share for helping around the shop.',
            blurb: 'You shake the coins into your palm. +₱$tips.',
            icon: Icons.savings_rounded,
            minutes: 5,
            moneyGain: tips,
            oncePerDay: true,
            onceMessage: 'You already emptied the jar today.',
            stampDayFlag: 'repair_tips_taken_day',
          ),
        ],
      );
    }

    return _make(
      title: 'Tip Jar',
      tagline: 'A clear jar beside the counter.',
      intro:
          'A clear jar sits beside the counter. It is empty so far today. '
          'A small note taped to it reads: “Tips are shared for every job and '
          'favor.”',
      icon: Icons.savings_outlined,
      actions: const [
        VenueAction(
          id: 'tip_check',
          label: 'Read the note on the jar',
          detail: 'Help around the shop or finish an order.',
          blurb:
              'Help around the shop or finish a repair order, then come back '
              'to collect your tips.',
          icon: Icons.info_outline_rounded,
          minutes: 2,
        ),
      ],
    );
  }

  static Venue _looseWrench(GameState gs) {
    final returnedToday =
        gs.flags[venueDailyFlagKey(venueId, 'wrench_return')] == gs.time.day;
    if (returnedToday) {
      return _make(
        title: 'Loose Wrench',
        tagline: 'A 12mm wrench, left behind.',
        intro:
            'Boss Rudy already has this wrench back in his pocket. This one '
            'on the floor can wait for tomorrow.',
        icon: Icons.handyman_rounded,
        actions: const [
          VenueAction(
            id: 'wrench_look',
            label: 'Leave the wrench where it is',
            detail: 'It has found a spot for today.',
            blurb: 'You step around the wrench and leave it be.',
            icon: Icons.visibility_rounded,
            minutes: 1,
          ),
        ],
      );
    }
    return _make(
      title: 'Loose Wrench',
      tagline: 'A 12mm wrench, left behind.',
      intro:
          'A loose 12mm wrench lies on the floor, left behind by the last '
          'job. Boss Rudy has been patting his empty pocket all morning.',
      icon: Icons.handyman_rounded,
      actions: const [
        VenueAction(
          id: 'wrench_return',
          label: 'Return the wrench to Boss Rudy',
          detail: 'He will stop patting his empty pocket.',
          blurb:
              'Boss Rudy turns the wrench over, nods, and slips you a quiet '
              'thank-you. Charm +1.',
          icon: Icons.handshake_rounded,
          minutes: 5,
          charm: 1,
          oncePerDay: true,
          onceMessage: 'You already returned today\'s wrench.',
        ),
      ],
    );
  }
}

/// Convenience alias so game code can ask for stateful repair scenes
/// without importing the catalog.
Venue? repairShopFeatureVenue(
  GameState gs,
  String locationId,
  String featureKey,
) => RepairShopFeatures.venueFor(gs, locationId, featureKey);

/// Art keys that are handled by [RepairShopFeatures] (kept in sync with
/// [PropFeatureCatalog.statefulKeys]).
const Set<String> repairShopStatefulKeys = PropFeatureCatalog.statefulKeys;
