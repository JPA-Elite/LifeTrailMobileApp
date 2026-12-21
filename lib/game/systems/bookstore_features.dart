import 'package:flutter/material.dart';

import '../../models/venue.dart';
import '../state/game_state.dart';
import 'venue_system.dart';

/// One book-store event pinned to the community board.
class BookstoreEvent {
  const BookstoreEvent({
    required this.title,
    required this.host,
    required this.detail,
    required this.minutes,
    required this.energy,
    required this.icon,
    required this.blurb,
    this.happiness = 0,
    this.intelligence = 0,
    this.education = 0,
    this.charm = 0,
  });

  final String title;
  final String host;
  final String detail;
  final int minutes;

  /// Energy the event costs (stored as a positive number).
  final int energy;
  final IconData icon;
  final String blurb;
  final int happiness;
  final int intelligence;
  final int education;
  final int charm;
}

/// State-aware scenes for the book store's creative props.
///
/// The static ones (manga shelf, study guides, new arrivals, magazines, study
/// desk, stationery, shop cat) live in [PropFeatureCatalog]. These need live
/// game state: the day's events, the clock, the club-card stamps, the next-day
/// order and the misplaced book. Each one still opens in the normal
/// [VenueSceneScreen], so costs, time and rewards go through
/// [applyVenueAction].
class BookstoreFeatures {
  const BookstoreFeatures._();

  static const String venueId = 'bookstore';

  // --- Community event board ----------------------------------------------

  /// Eight reusable events. Three are pinned up each day.
  static const List<BookstoreEvent> eventPool = [
    BookstoreEvent(
      title: 'Story Time',
      host: 'Tita Fely',
      detail: 'Picture books in the kids corner',
      minutes: 25,
      energy: 5,
      icon: Icons.auto_stories_rounded,
      blurb: 'You read two picture books out loud with all the voices.',
      happiness: 2,
    ),
    BookstoreEvent(
      title: 'Book Club',
      host: 'Clerk Leni',
      detail: 'This month’s pick, chapter by chapter',
      minutes: 40,
      energy: 6,
      icon: Icons.menu_book_rounded,
      blurb:
          'Everyone argues about the ending. You leave with three new picks.',
      happiness: 2,
      intelligence: 1,
    ),
    BookstoreEvent(
      title: 'Poetry Open Mic',
      host: 'The Breakroom Poets',
      detail: 'Read one, or just listen',
      minutes: 30,
      energy: 4,
      icon: Icons.record_voice_over_rounded,
      blurb: 'You snap your fingers after every poem and read one of your own.',
      happiness: 1,
      charm: 2,
    ),
    BookstoreEvent(
      title: 'Study Circle',
      host: 'Paolo',
      detail: 'Math review at the long table',
      minutes: 45,
      energy: 6,
      icon: Icons.school_rounded,
      blurb:
          'You work through a page of problems together, then check answers.',
      education: 1,
      intelligence: 1,
    ),
    BookstoreEvent(
      title: 'Manga Swap',
      host: 'Mia',
      detail: 'Trade a volume, take a volume',
      minutes: 20,
      energy: 4,
      icon: Icons.swap_horiz_rounded,
      blurb: 'You swap a well-read volume for one you have not tried yet.',
      happiness: 2,
    ),
    BookstoreEvent(
      title: 'Author Signing',
      host: 'Lola Carmen',
      detail: 'A local mystery writer',
      minutes: 30,
      energy: 5,
      icon: Icons.edit_rounded,
      blurb: 'Lola signs your copy and tells you where the next book is set.',
      intelligence: 1,
      charm: 2,
    ),
    BookstoreEvent(
      title: 'Cover Workshop',
      host: 'Kuya Dado',
      detail: 'Design your own book cover',
      minutes: 25,
      energy: 5,
      icon: Icons.brush_rounded,
      blurb: 'You paint a tiny lighthouse on a blank cover and let it dry.',
      happiness: 2,
    ),
    BookstoreEvent(
      title: 'Book Quiz Bee',
      host: 'Clerk Leni',
      detail: 'Trivia in teams of two',
      minutes: 30,
      energy: 6,
      icon: Icons.quiz_rounded,
      blurb: 'Your team wins on a tie-breaker about famous opening lines.',
      intelligence: 2,
    ),
  ];

  /// How many events are pinned to the board each day.
  static const int eventsPerDay = 3;

  /// The events pinned to the board on [day]. Picks three distinct events,
  /// and the set changes as the days pass.
  static List<BookstoreEvent> eventsForDay(int day) {
    final n = eventPool.length;
    final start = ((day - 1) * 3) % n;
    return [
      for (var i = 0; i < eventsPerDay; i++) eventPool[(start + i * 2) % n],
    ];
  }

  // --- Readers club card ---------------------------------------------------

  /// Stamps needed to fill the club card and claim the reader reward.
  static const int stampsForReward = 3;

  /// Stamps earned so far today from events and favors.
  static int stampsToday(GameState gs) {
    if (gs.flags['bookstore_stamps_day'] != gs.time.day) return 0;
    return gs.flags['bookstore_stamps_total'] ?? 0;
  }

  // --- Book order desk -----------------------------------------------------

  static const int orderCost = 20;
  static const String orderDayFlag = 'bookstore_order_day';

  // --- Store radio ---------------------------------------------------------

  static const List<(String, String)> stations = [
    (
      'DWKR Oldies 104',
      'A soft old ballad drifts between the shelves. Someone hums along.',
    ),
    ('DZ-Bookworm', 'A caller wins a novel and shouts the title over the air.'),
    (
      'Radio Reposo',
      'The announcer reads the weather: sunny, with a light breeze by noon.',
    ),
    (
      'Bayan Beats',
      'A fast pop song makes the front door bell bounce in time.',
    ),
    ('Lamplight Jazz', 'A slow saxophone tune curls around the reading nook.'),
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

  // --- Reading challenge board --------------------------------------------

  /// The five genres that appear on the chalk reading challenge.
  static const List<String> challengeGenres = [
    'mystery',
    'romance',
    'science fiction',
    'history',
    'poetry',
  ];

  /// Builds the live venue for [featureKey], or null for any other prop.
  static Venue? venueFor(GameState gs, String locationId, String featureKey) {
    if (locationId != venueId) return null;
    switch (featureKey) {
      case 'bookstore_event_board.png':
        return _eventBoard(gs);
      case 'bookstore_club_card.png':
        return _clubCard(gs);
      case 'bookstore_challenge_board.png':
        return _challengeBoard(gs);
      case 'bookstore_radio.png':
        return _radio(gs);
      case 'bookstore_order_desk.png':
        return _orderDesk(gs);
      case 'bookstore_misfiled_book.png':
        return _misplacedBook(gs);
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
      subtitle: 'Book Store',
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

  static Venue _eventBoard(GameState gs) {
    final events = eventsForDay(gs.time.day);
    final doneCount = [
      for (var i = 0; i < events.length; i++)
        if (gs.flags[venueDailyFlagKey(venueId, 'event_$i')] == gs.time.day) 1,
    ].length;
    final allDone = doneCount >= events.length;
    final intro = allDone
        ? 'Every event for today has been joined. New flyers go up tomorrow '
              'morning.'
        : 'The board for Day ${gs.time.day} holds ${events.length} shop '
              'events. You have joined $doneCount of them. Every event adds '
              'a stamp to your club card.';
    return _make(
      title: 'Community Event Board',
      tagline: 'Flyers, pins and a busy week at the shop.',
      intro: intro,
      icon: Icons.event_rounded,
      actions: [
        for (var i = 0; i < events.length; i++) _eventAction(events[i], i),
      ],
    );
  }

  static VenueAction _eventAction(BookstoreEvent event, int index) {
    return VenueAction(
      id: 'event_$index',
      label: 'Join: ${event.title}',
      detail: '${event.host} · ${event.detail}',
      blurb: '${event.blurb} Stamp earned for your club card.',
      icon: event.icon,
      minutes: event.minutes,
      energyDelta: -event.energy,
      happiness: event.happiness,
      intelligence: event.intelligence,
      education: event.education,
      charm: event.charm,
      oncePerDay: true,
      onceMessage: 'You already joined that event today.',
      incrementFlag: 'bookstore_events_total',
      dailyCounter: 'bookstore_stamps',
    );
  }

  static Venue _clubCard(GameState gs) {
    final stamps = stampsToday(gs);
    final claimedToday = gs.flags['bookstore_club_claimed_day'] == gs.time.day;

    if (claimedToday) {
      return _make(
        title: 'Readers Club Card',
        tagline: 'A paper card, one stamp per event.',
        intro:
            'Your card is stamped and tucked back into the stand for today. '
            'New stamps start with the next event or favor.',
        icon: Icons.loyalty_rounded,
        actions: const [
          VenueAction(
            id: 'club_read',
            label: 'Read the club card',
            detail: 'Three stars mean a free notebook.',
            blurb:
                'You check the rules on the back: three stamps in a day '
                'earns a free notebook.',
            icon: Icons.info_outline_rounded,
            minutes: 2,
          ),
        ],
      );
    }

    if (stamps >= stampsForReward) {
      return _make(
        title: 'Readers Club Card',
        tagline: 'A paper card, one stamp per event.',
        intro:
            'Today’s card is full: $stamps stamps from events and favors. '
            'Show it at the counter for your reader reward.',
        icon: Icons.card_giftcard_rounded,
        actions: const [
          VenueAction(
            id: 'club_claim',
            label: 'Claim your reader reward',
            detail: 'A free notebook for a full card.',
            blurb:
                'Clerk Leni stamps the card and slides a fresh notebook '
                'across the counter. +1 Notebook, Mood +1.',
            icon: Icons.card_giftcard_rounded,
            minutes: 5,
            happiness: 1,
            itemId: 'notebook',
            itemCount: 1,
            oncePerDay: true,
            onceMessage: 'You already claimed today’s reward.',
            stampDayFlag: 'bookstore_club_claimed_day',
          ),
        ],
      );
    }

    final intro = stamps == 0
        ? 'A paper card sits in a little wooden stand on the counter. Each '
              'event you join or favor you do around the shop earns one '
              'stamp. Three stamps make a full card.'
        : 'Today your card holds $stamps of $stampsForReward stars. Join an '
              'event on the community board, or shelve returns by the radio, '
              'to fill it.';
    return _make(
      title: 'Readers Club Card',
      tagline: 'A paper card, one stamp per event.',
      intro: intro,
      icon: Icons.loyalty_rounded,
      actions: const [
        VenueAction(
          id: 'club_check',
          label: 'Check your stamps',
          detail: 'Three stamps fill the card.',
          blurb:
              'You count the stars on the card and slide it back into '
              'the stand.',
          icon: Icons.star_outline_rounded,
          minutes: 2,
        ),
      ],
    );
  }

  static Venue _challengeBoard(GameState gs) {
    final marks = gs.flags['bookstore_challenge_marks'] ?? 0;
    final events = gs.flags['bookstore_events_total'] ?? 0;
    final complete = marks >= challengeGenres.length;
    final drawn = marks.clamp(0, challengeGenres.length);
    final String intro;
    if (complete) {
      intro =
          'The reading challenge is complete: mystery, romance, science '
          'fiction, history and poetry are all ticked off in chalk. Events '
          'joined so far: $events.';
    } else if (drawn == 0) {
      intro =
          'A chalk list on the easel waits for its first tick: mystery, '
          'romance, science fiction, history and poetry. Events joined so '
          'far: $events.';
    } else {
      final ticked = challengeGenres.take(drawn).join(', ');
      intro =
          'The chalk list shows the $ticked ticked off. Events joined so '
          'far: $events.';
    }
    final actions = <VenueAction>[
      if (!complete)
        VenueAction(
          id: 'challenge_read',
          label: 'Read a ${challengeGenres[drawn]} book and tick it off',
          detail:
              'Genre ${drawn + 1} of ${challengeGenres.length} on the list.',
          blurb:
              'You finish a chapter of ${challengeGenres[drawn]} and add a '
              'chalk tick. Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 20,
          energyDelta: -3,
          intelligence: 1,
          oncePerDay: true,
          onceMessage: 'The chalk is down for today. Come back tomorrow.',
          incrementFlag: 'bookstore_challenge_marks',
        )
      else
        VenueAction(
          id: 'challenge_show',
          label: 'Show the finished list to Clerk Leni',
          detail: 'Five genres, five ticks.',
          blurb:
              'Clerk Leni reads every tick and claps once. Mood +1, '
              'Charm +1.',
          icon: Icons.star_rounded,
          minutes: 5,
          happiness: 1,
          charm: 1,
          oncePerDay: true,
          onceMessage: 'You already showed her today. The chalk will keep.',
        ),
      const VenueAction(
        id: 'challenge_study',
        label: 'Study the reading list',
        detail: 'One tick for every genre.',
        blurb: 'You plan your next five books in your head.',
        icon: Icons.visibility_rounded,
        minutes: 2,
      ),
    ];
    return _make(
      title: 'Reading Challenge Board',
      tagline: 'Chalk ticks and five genres to try.',
      intro: intro,
      icon: Icons.design_services_rounded,
      actions: actions,
    );
  }

  static Venue _radio(GameState gs) {
    final station = stationNow(gs);
    return _make(
      title: 'Store Radio',
      tagline: 'Oldies, weather, and a little static.',
      intro:
          'A wooden radio sits by the community board with its dial lit '
          'amber. ${station.$1} is playing: ${station.$2}',
      icon: Icons.radio_rounded,
      actions: [
        VenueAction(
          id: 'radio_listen',
          label: 'Listen to ${station.$1}',
          detail: 'One song before the next chapter.',
          blurb: 'You tap your foot while the radio plays. Mood +1.',
          icon: Icons.music_note_rounded,
          minutes: 10,
          happiness: 1,
          oncePerDay: true,
          onceMessage: 'You have listened enough today. Come back tomorrow.',
        ),
        const VenueAction(
          id: 'radio_shelve',
          label: 'Shelve the returns cart while the music plays',
          detail: 'Borrowed books back on their shelves.',
          blurb:
              'You slide the returns back into place in time with the song. '
              '+₱10, Strength +1. Stamp earned for your club card.',
          icon: Icons.auto_stories_rounded,
          minutes: 15,
          energyDelta: -3,
          strength: 1,
          moneyGain: 10,
          dailyCounter: 'bookstore_stamps',
        ),
      ],
    );
  }

  static Venue _orderDesk(GameState gs) {
    final orderDay = gs.flags[orderDayFlag] ?? 0;
    final orderedToday = orderDay == gs.time.day;
    final ready = orderDay > 0 && orderDay < gs.time.day;

    if (orderedToday) {
      return _make(
        title: 'Book Order Desk',
        tagline: 'A clipboard, a pencil, and wrapped parcels.',
        intro:
            'You already placed an order today. The supplier said it '
            'arrives first thing tomorrow morning.',
        icon: Icons.phone_in_talk_rounded,
        actions: const [
          VenueAction(
            id: 'order_wait',
            label: 'Call the supplier again',
            detail: 'Maybe it is on the truck already.',
            blurb: 'The supplier laughs. “Tomorrow morning, I promise.”',
            icon: Icons.phone_rounded,
            minutes: 5,
          ),
        ],
      );
    }

    if (ready) {
      return _make(
        title: 'Book Order Desk',
        tagline: 'A clipboard, a pencil, and wrapped parcels.',
        intro:
            'A brown paper parcel sits on the order stand with your name on '
            'it. The book you ordered has arrived.',
        icon: Icons.local_shipping_rounded,
        actions: const [
          VenueAction(
            id: 'order_collect',
            label: 'Collect your ordered book',
            detail: 'Unwrap it and read the first chapter here.',
            blurb:
                'You untie the string and read the first chapter right at '
                'the stand. Mood +2, Intelligence +1.',
            icon: Icons.local_shipping_rounded,
            minutes: 15,
            happiness: 2,
            intelligence: 1,
            oncePerDay: true,
            onceMessage: 'You already collected the parcel today.',
            clearFlag: orderDayFlag,
          ),
        ],
      );
    }

    return _make(
      title: 'Book Order Desk',
      tagline: 'A clipboard, a pencil, and wrapped parcels.',
      intro:
          'A clipboard and a pencil sit on the order stand beside a neat '
          'stack of wrapped parcels. The supplier answers on the second '
          'ring. Order one book today, collect it tomorrow.',
      icon: Icons.phone_in_talk_rounded,
      actions: const [
        VenueAction(
          id: 'order_book',
          label: 'Order a special book (₱$orderCost)',
          detail: 'The supplier delivers first thing tomorrow.',
          blurb:
              'You write the title on the pad and pay the deposit. '
              'It arrives tomorrow morning.',
          icon: Icons.shopping_cart_checkout_rounded,
          moneyCost: orderCost,
          minutes: 5,
          oncePerDay: true,
          onceMessage: 'You already placed today’s order.',
          stampDayFlag: orderDayFlag,
        ),
      ],
    );
  }

  static Venue _misplacedBook(GameState gs) {
    final returnedToday =
        gs.flags[venueDailyFlagKey(venueId, 'book_return')] == gs.time.day;
    if (returnedToday) {
      return _make(
        title: 'Misplaced Book',
        tagline: 'A red hardcover, left behind.',
        intro:
            'The misplaced book is back on its shelf where it belongs. '
            'Anything else left out can wait for tomorrow.',
        icon: Icons.menu_book_rounded,
        actions: const [
          VenueAction(
            id: 'book_leave',
            label: 'Leave it on the shelf',
            detail: 'It has found its spot for today.',
            blurb: 'You straighten the spine and step away.',
            icon: Icons.visibility_rounded,
            minutes: 1,
          ),
        ],
      );
    }
    return _make(
      title: 'Misplaced Book',
      tagline: 'A red hardcover, left behind.',
      intro:
          'A red hardcover with a gold ribbon bookmark lies out of place on '
          'the floor. Some reader walked off without it.',
      icon: Icons.menu_book_rounded,
      actions: const [
        VenueAction(
          id: 'book_return',
          label: 'Return it to the right shelf',
          detail: 'Slide it back between its friends.',
          blurb:
              'You carry the book back to its shelf, and a shopper smiles '
              'at you. Charm +1. Stamp earned for your club card.',
          icon: Icons.handshake_rounded,
          minutes: 5,
          charm: 1,
          oncePerDay: true,
          onceMessage: 'You already returned today’s book.',
          dailyCounter: 'bookstore_stamps',
        ),
        VenueAction(
          id: 'book_title',
          label: 'Read the title',
          detail: 'A red cover, gold ribbon.',
          blurb:
              'You check the spine and leave it for a minute. Someone will '
              'be looking for it.',
          icon: Icons.visibility_rounded,
          minutes: 1,
        ),
      ],
    );
  }
}

/// Convenience alias so game code can ask for stateful book-store scenes
/// without importing the catalog.
Venue? bookstoreFeatureVenue(
  GameState gs,
  String locationId,
  String featureKey,
) => BookstoreFeatures.venueFor(gs, locationId, featureKey);

/// Art keys that are handled by [BookstoreFeatures] (kept in sync with
/// `PropFeatureCatalog.statefulKeys`).
const Set<String> bookstoreStatefulKeys = {
  'bookstore_event_board.png',
  'bookstore_challenge_board.png',
  'bookstore_radio.png',
  'bookstore_order_desk.png',
  'bookstore_club_card.png',
  'bookstore_misfiled_book.png',
};
