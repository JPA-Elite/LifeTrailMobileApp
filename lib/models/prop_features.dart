import 'package:flutter/material.dart';

import 'venue.dart';

/// A working activity for a secondary furniture prop inside a town building
/// (a blackboard, fountain, espresso machine, washer, and so on).
class PropFeature {
  const PropFeature({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.tagline,
    required this.intro,
    required this.icon,
    required this.actions,
  });

  /// Art file name of the prop, e.g. `school_blackboard.png`.
  final String key;
  final String title;
  final String subtitle;
  final String tagline;
  final String intro;
  final IconData icon;
  final List<VenueAction> actions;
}

/// Every secondary prop feature, keyed by its art file. Each one opens the
/// regular venue scene UI with its own title, art and real actions that spend
/// time, energy and money through [applyVenueAction].
class PropFeatureCatalog {
  const PropFeatureCatalog._();

  static PropFeature? forArt(String? art) => art == null ? null : _byArt[art];

  /// Props that open a feature scene built from live game state. The repair
  /// shop scenes (daily job board, tip jar, parts phone, radio, chalkboard,
  /// loose wrench) are assembled in `repairShopFeatureVenue`; the book store
  /// scenes (event board, club card, reading challenge, radio, order desk,
  /// misplaced book) are assembled in `bookstoreFeatureVenue`; the other
  /// town buildings' daily boards are assembled in `townFeatureVenue`.
  static const Set<String> statefulKeys = {
    'repair_job_board.png',
    'repair_chalkboard.png',
    'repair_radio.png',
    'repair_phone.png',
    'repair_tip_jar.png',
    'repair_wrench.png',
    'bookstore_event_board.png',
    'bookstore_challenge_board.png',
    'bookstore_radio.png',
    'bookstore_order_desk.png',
    'bookstore_club_card.png',
    'bookstore_misfiled_book.png',
    'school_notice_board.png',
    'plaza_lost_found.png',
    'church_notice_board.png',
    'park_notice_board.png',
    'cafe_special_board.png',
    'bank_rates_board.png',
    'mall_promo_board.png',
    'supermarket_deals_board.png',
    'pizzahut_special_board.png',
    'hospital_schedule_board.png',
    'restaurant_menu_board.png',
    'laundry_lost_sock_board.png',
    'police_blotter.png',
    'computer_ticket_board.png',
    'amusement_prize_booth.png',
    'beach_surf_board.png',
    'fishing_catch_board.png',
    'hotel_concierge_board.png',
  };

  /// True when this art opens any feature scene (static or stateful).
  static bool isFeatureArt(String? art) =>
      art != null && (_byArt.containsKey(art) || statefulKeys.contains(art));

  /// Builds the full-screen [Venue] for [featureKey] inside [locationId],
  /// borrowing the building's scene art and palette while keeping the
  /// location's opening hours.
  static Venue? venueFor(String locationId, String featureKey) {
    final base = VenueCatalog.forId(locationId);
    final feature = _byArt[featureKey];
    if (base == null || feature == null) return null;
    return Venue(
      id: base.id,
      title: feature.title,
      subtitle: feature.subtitle,
      tagline: feature.tagline,
      intro: feature.intro,
      icon: feature.icon,
      scene: base.scene,
      background: base.background,
      panel: base.panel,
      accent: base.accent,
      glow: base.glow,
      ink: base.ink,
      muted: base.muted,
      accentInk: base.accentInk,
      actions: feature.actions,
    );
  }

  static final Map<String, PropFeature> _byArt = {
    'school_blackboard.png': const PropFeature(
      key: 'school_blackboard.png',
      title: 'Blackboard',
      subtitle: 'Classroom 2-B · School',
      tagline: 'Chalk dust and tomorrow’s quiz.',
      intro:
          'The board is still smudged from the last lesson. A corner of the '
          'wooden tray holds three stubby pieces of chalk.',
      icon: Icons.edit_note_rounded,
      actions: [
        VenueAction(
          id: 'copy_notes',
          label: 'Copy the homework notes',
          detail: 'Every formula, neatly into your notebook.',
          blurb: 'You copy the notes before the board is wiped. Education +1.',
          icon: Icons.menu_book_rounded,
          minutes: 15,
          energyDelta: -2,
          education: 1,
        ),
        VenueAction(
          id: 'bonus_problem',
          label: 'Solve the bonus problem',
          detail: 'The one with the extra star beside it.',
          blurb: 'The answer clicks halfway through. Intelligence +1.',
          icon: Icons.calculate_rounded,
          minutes: 20,
          energyDelta: -4,
          intelligence: 1,
        ),
        VenueAction(
          id: 'quiz_reminders',
          label: 'Read the quiz reminders',
          detail: 'Dates, chapters, and one warning about calculators.',
          blurb: 'You note the quiz date in the margin of your hand.',
          icon: Icons.event_note_rounded,
          minutes: 5,
        ),
      ],
    ),
    'school_desk.png': const PropFeature(
      key: 'school_desk.png',
      title: 'Class Desk',
      subtitle: 'Classroom 2-B · School',
      tagline: 'Carved initials and a wobbly leg.',
      intro:
          'A wooden desk with a pencil groove and a scratched-on heart. '
          'The seat is warm from the morning sun.',
      icon: Icons.chair_alt_rounded,
      actions: [
        VenueAction(
          id: 'take_notes',
          label: 'Listen and take notes',
          detail: 'Head down, pen moving.',
          blurb:
              'You fill a page and surprise yourself by understanding it. '
              'Education +1, Intelligence +1.',
          icon: Icons.school_rounded,
          minutes: 45,
          energyDelta: -5,
          education: 1,
          intelligence: 1,
        ),
        VenueAction(
          id: 'doodle',
          label: 'Doodle in the margins',
          detail: 'A tiny comic strip about the teacher.',
          blurb: 'The doodle is actually good. You feel a little lighter.',
          icon: Icons.draw_rounded,
          minutes: 10,
          happiness: 1,
        ),
        VenueAction(
          id: 'desk_rest',
          label: 'Rest your eyes at the desk',
          detail: 'Just until the bell rings.',
          blurb: 'You lean back and breathe. Energy +5.',
          icon: Icons.self_improvement_rounded,
          minutes: 15,
          energyDelta: 5,
        ),
      ],
    ),
    'school_lockers.png': const PropFeature(
      key: 'school_lockers.png',
      title: 'Lockers',
      subtitle: 'Hallway · School',
      tagline: 'Dented doors and one squeaky hinge.',
      intro:
          'Rows of teal lockers line the wall. Somebody left a magnet '
          'holding a photo to number 41.',
      icon: Icons.lock_rounded,
      actions: [
        VenueAction(
          id: 'tidy_locker',
          label: 'Tidy your locker',
          detail: 'Books upright, loose papers recycled.',
          blurb: 'You find two pens and a forgotten granola bar. Mood +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 10,
          happiness: 1,
        ),
        VenueAction(
          id: 'lost_found',
          label: 'Check the lost-and-found shelf',
          detail: 'One glove, a lunchbox, and a very old eraser.',
          blurb: 'You match two lonely gloves together. Intelligence +1.',
          icon: Icons.search_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        VenueAction(
          id: 'store_bag',
          label: 'Stow your bag between classes',
          detail: 'Hands free for the hallway rush.',
          blurb: 'You swing the bag in and click the door shut. Energy +3.',
          icon: Icons.backpack_rounded,
          minutes: 5,
          energyDelta: 3,
        ),
      ],
    ),
    'school_library.png': const PropFeature(
      key: 'school_library.png',
      title: 'Library Shelf',
      subtitle: 'Library · School',
      tagline: 'Old paper and quiet footsteps.',
      intro:
          'The shelf is packed with textbooks older than you are, plus a '
          'few novels somebody slipped between them.',
      icon: Icons.local_library_rounded,
      actions: [
        VenueAction(
          id: 'read_reference',
          label: 'Read a reference book',
          detail: 'A chapter that actually explains it.',
          blurb:
              'The diagrams make more sense than the blackboard did. '
              'Education +1, Intelligence +1.',
          icon: Icons.auto_stories_rounded,
          minutes: 45,
          energyDelta: -6,
          education: 1,
          intelligence: 1,
        ),
        VenueAction(
          id: 'borrow_novel',
          label: 'Borrow a novel for later',
          detail: 'Something with a map on the first page.',
          blurb:
              'You tuck the novel into your bag. Something to look '
              'forward to. Mood +2.',
          icon: Icons.book_rounded,
          minutes: 20,
          happiness: 2,
        ),
        VenueAction(
          id: 'return_books',
          label: 'Return the books on time',
          detail: 'The librarian nods her approval.',
          blurb: 'Stacked neatly, cards stamped. Charm +1.',
          icon: Icons.library_add_check_rounded,
          minutes: 10,
          charm: 1,
        ),
      ],
    ),
    'plaza_fountain.png': const PropFeature(
      key: 'plaza_fountain.png',
      title: 'Fountain',
      subtitle: 'Fountain square · Plaza',
      tagline: 'Coins glitter under the water.',
      intro:
          'Water arcs from the centre and drops back with a soft clatter. '
          'A few coins catch the light at the bottom.',
      icon: Icons.water_drop_rounded,
      actions: [
        VenueAction(
          id: 'make_wish',
          label: 'Toss a coin and make a wish',
          detail: 'One wish, no receipt.',
          blurb:
              'The coin flips twice and vanishes. You feel a little '
              'lighter. Mood +2.',
          icon: Icons.savings_rounded,
          moneyCost: 5,
          minutes: 5,
          happiness: 2,
        ),
        VenueAction(
          id: 'cool_hands',
          label: 'Cool your hands in the water',
          detail: 'Cold, clean, and loud up close.',
          blurb: 'The spray cools your face. Energy +3.',
          icon: Icons.grain_rounded,
          minutes: 5,
          energyDelta: 3,
        ),
        VenueAction(
          id: 'fountain_photo',
          label: 'Take a photo by the fountain',
          detail: 'Water droplets in the frame.',
          blurb: 'The photo turns out better than expected. Charm +1.',
          icon: Icons.photo_camera_rounded,
          minutes: 10,
          charm: 1,
          happiness: 1,
        ),
      ],
    ),
    'plaza_stall.png': const PropFeature(
      key: 'plaza_stall.png',
      title: 'Fruit Stall',
      subtitle: 'Market row · Plaza',
      tagline: 'Fresh fruit stacked in bright pyramids.',
      intro:
          'The stall shades its fruit under a striped awning. A fan '
          'whirrs behind the vendor, and everything smells sweet.',
      icon: Icons.storefront_rounded,
      actions: [
        VenueAction(
          id: 'buy_fruit',
          label: 'Buy a bag of fresh vegetables',
          detail: 'Picked this morning.',
          blurb:
              'The vendor ties the bag and adds a tomato for luck. '
              '+1 Vegetables.',
          icon: Icons.local_florist_rounded,
          moneyCost: 15,
          minutes: 5,
          itemId: 'vegetables',
          itemCount: 1,
        ),
        VenueAction(
          id: 'free_sample',
          label: 'Taste a free sample',
          detail: 'One slice of something sweet.',
          blurb: 'The sample is sweeter than it looks. Mood +1.',
          icon: Icons.icecream_rounded,
          minutes: 5,
          happiness: 1,
        ),
        VenueAction(
          id: 'chat_vendor',
          label: 'Chat with the vendor',
          detail: 'She knows every rumour in the square.',
          blurb: 'You hear about the festival and the new bakery. Charm +1.',
          icon: Icons.forum_rounded,
          minutes: 15,
          charm: 1,
        ),
      ],
    ),
    'church_candles.png': const PropFeature(
      key: 'church_candles.png',
      title: 'Candle Stand',
      subtitle: 'St. Agnes · Church',
      tagline: 'Small flames in red glass.',
      intro:
          'A rack of candles glows beside the pews. A tin box for coins '
          'sits quietly underneath.',
      icon: Icons.local_fire_department_rounded,
      actions: [
        VenueAction(
          id: 'light_candle',
          label: 'Light a candle',
          detail: 'A small flame for a large hope.',
          blurb: 'The wick catches and steadies. Mood +2.',
          icon: Icons.local_fire_department_rounded,
          moneyCost: 10,
          minutes: 10,
          happiness: 2,
          setFlag: 'lit_church_candle',
        ),
        VenueAction(
          id: 'prayer_note',
          label: 'Write a prayer note',
          detail: 'A folded slip of paper for the box.',
          blurb: 'You write a name and fold it twice. Your shoulders drop.',
          icon: Icons.edit_rounded,
          minutes: 10,
          happiness: 1,
        ),
        VenueAction(
          id: 'restock_candles',
          label: 'Restock the candle tray',
          detail: 'Fresh candles from the cupboard.',
          blurb: 'You line them up straight. The caretaker smiles. Charm +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 20,
          energyDelta: -4,
          charm: 1,
          happiness: 1,
        ),
      ],
    ),
    'church_pew.png': const PropFeature(
      key: 'church_pew.png',
      title: 'Quiet Pew',
      subtitle: 'St. Agnes · Church',
      tagline: 'Worn wood and a little peace.',
      intro:
          'The polished pew faces the altar. Coloured light from the windows '
          'falls across the red runner, and the air stays cool and still.',
      icon: Icons.airline_seat_recline_normal_rounded,
      actions: [
        VenueAction(
          id: 'pew_rest',
          label: 'Sit quietly and breathe',
          detail: 'No phone, no clock, just the hush.',
          blurb: 'The building breathes around you. Energy +5, Mood +1.',
          icon: Icons.airline_seat_recline_normal_rounded,
          minutes: 20,
          energyDelta: 5,
          happiness: 1,
        ),
        VenueAction(
          id: 'pew_hymnal',
          label: 'Read the old hymnal',
          detail: 'A worn book tucked in the rack.',
          blurb: 'You hum a verse you almost remember. Charm +1.',
          icon: Icons.menu_book_rounded,
          minutes: 10,
          charm: 1,
        ),
        VenueAction(
          id: 'pew_prayer_note',
          label: 'Leave a note in the prayer box',
          detail: 'A folded slip for the box at the aisle end.',
          blurb: 'You write a short note and tuck it in the box. Mood +2.',
          icon: Icons.edit_rounded,
          minutes: 5,
          happiness: 2,
          oncePerDay: true,
          onceMessage: 'You already left a note today.',
        ),
      ],
    ),
    'park_pond.png': const PropFeature(
      key: 'park_pond.png',
      title: 'Park Pond',
      subtitle: 'Riverside green · Park',
      tagline: 'Ducks, reeds, and slow rings on the water.',
      intro:
          'The pond reflects the willow branches. Ducks paddle over to '
          'see whether you have anything for them.',
      icon: Icons.water_rounded,
      actions: [
        VenueAction(
          id: 'feed_ducks',
          label: 'Feed the ducks',
          detail: 'They have no manners and no shame.',
          blurb:
              'A bold duck takes bread from your hand. You laugh out '
              'loud. Mood +2.',
          icon: Icons.emoji_nature_rounded,
          moneyCost: 5,
          minutes: 15,
          happiness: 2,
        ),
        VenueAction(
          id: 'skip_stones',
          label: 'Skip stones across the pond',
          detail: 'Four skips is a good day.',
          blurb: 'Your best stone skips five times. Strength +1.',
          icon: Icons.circle_rounded,
          minutes: 10,
          energyDelta: -2,
          strength: 1,
          happiness: 1,
        ),
        VenueAction(
          id: 'watch_ripples',
          label: 'Watch the ripples',
          detail: 'Nothing to do, nowhere to be.',
          blurb: 'The rings widen and fade. Energy +4, Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 15,
          energyDelta: 4,
          happiness: 1,
        ),
      ],
    ),
    'park_tree.png': const PropFeature(
      key: 'park_tree.png',
      title: 'Old Tree',
      subtitle: 'Riverside green · Park',
      tagline: 'Deep shade and birds somewhere above.',
      intro:
          'The trunk is wide enough to lean against. A low branch offers '
          'a seat, and leaves shift overhead in the breeze.',
      icon: Icons.park_rounded,
      actions: [
        VenueAction(
          id: 'shade_rest',
          label: 'Rest in the shade',
          detail: 'Cool grass, quiet leaves.',
          blurb:
              'You lean back against the bark and close your eyes. '
              'Energy +12, Mood +1.',
          icon: Icons.self_improvement_rounded,
          minutes: 25,
          energyDelta: 12,
          happiness: 1,
        ),
        VenueAction(
          id: 'climb_branch',
          label: 'Climb the low branch',
          detail: 'Higher than it looks from the ground.',
          blurb: 'You pull yourself up and look over the park. Strength +1.',
          icon: Icons.terrain_rounded,
          minutes: 10,
          energyDelta: -4,
          strength: 1,
        ),
        VenueAction(
          id: 'listen_birds',
          label: 'Listen to the birds',
          detail: 'Three different songs if you wait.',
          blurb: 'You spot a small brown bird on the branch. Mood +2.',
          icon: Icons.music_note_rounded,
          minutes: 15,
          happiness: 2,
        ),
      ],
    ),
    'cafe_espresso.png': const PropFeature(
      key: 'cafe_espresso.png',
      title: 'Espresso Machine',
      subtitle: 'Sunbeam Café',
      tagline: 'Steam hisses from the group head.',
      intro:
          'The chrome machine is warm to the touch. A clean cup waits on '
          'the tray beside a jug of cold milk.',
      icon: Icons.coffee_rounded,
      actions: [
        VenueAction(
          id: 'quick_espresso',
          label: 'Pull yourself a quick espresso',
          detail: 'A tiny cup with a strong kick.',
          blurb: 'The first sip wakes you right up. Energy +12.',
          icon: Icons.coffee_maker_rounded,
          moneyCost: 25,
          minutes: 10,
          energyDelta: 12,
        ),
        VenueAction(
          id: 'polish_wand',
          label: 'Polish the steam wand',
          detail: 'The barista slips you a tip.',
          blurb: 'You wipe the wand until it shines. +₱10, Charm +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 15,
          energyDelta: -3,
          moneyGain: 10,
          charm: 1,
        ),
        VenueAction(
          id: 'latte_art',
          label: 'Practice latte art',
          detail: 'A heart, or maybe a leaf.',
          blurb: 'Your leaf looks like a fern. Close enough. Charm +1.',
          icon: Icons.brush_rounded,
          minutes: 20,
          energyDelta: -4,
          charm: 1,
          happiness: 1,
        ),
      ],
    ),
    'cafe_table.png': const PropFeature(
      key: 'cafe_table.png',
      title: 'Café Table',
      subtitle: 'Sunbeam Café',
      tagline: 'Crumbs, a saucer, and a good view.',
      intro:
          'A small round table by the window. A couple of regulars sit '
          'nearby, and the playlist hums along.',
      icon: Icons.table_restaurant_rounded,
      actions: [
        VenueAction(
          id: 'wipe_table',
          label: 'Wipe down the table',
          detail: 'A quick hand with a clean cloth.',
          blurb: 'The owner drops a few coins on the table. +₱15.',
          icon: Icons.cleaning_services_rounded,
          minutes: 15,
          energyDelta: -4,
          moneyGain: 15,
        ),
        VenueAction(
          id: 'people_watch',
          label: 'People-watch from the table',
          detail: 'The whole town walks past.',
          blurb:
              'You nurse a glass of water and watch the street. '
              'Energy +3, Mood +1.',
          icon: Icons.chair_alt_rounded,
          minutes: 15,
          energyDelta: 3,
          happiness: 1,
        ),
        VenueAction(
          id: 'chat_regulars',
          label: 'Chat with the regulars',
          detail: 'They know every good story.',
          blurb: 'You hear a story about the old cinema. Charm +1.',
          icon: Icons.forum_rounded,
          minutes: 15,
          charm: 1,
        ),
      ],
    ),
    'bank_vault.png': const PropFeature(
      key: 'bank_vault.png',
      title: 'Vault Door',
      subtitle: 'First Bank',
      tagline: 'A steel door with a very serious handle.',
      intro:
          'The vault door is thicker than your arm. Brass bolts glint in '
          'the marble light, and a guard watches it politely.',
      icon: Icons.lock_rounded,
      actions: [
        VenueAction(
          id: 'safety_box',
          label: 'Ask about a safety deposit box',
          detail: 'Small, private, and safe.',
          blurb:
              'The clerk explains the yearly fee and hands you a '
              'brochure. Intelligence +1.',
          icon: Icons.inventory_2_rounded,
          minutes: 15,
          intelligence: 1,
        ),
        VenueAction(
          id: 'admire_vault',
          label: 'Admire the vault door',
          detail: 'Engineering as art.',
          blurb: 'You count the bolts twice. Intelligence +1.',
          icon: Icons.visibility_rounded,
          minutes: 5,
          intelligence: 1,
        ),
        VenueAction(
          id: 'security_notice',
          label: 'Read the security notice',
          detail: 'Never share your PIN with anyone.',
          blurb: 'You memorize the bank safety tips. Intelligence +1.',
          icon: Icons.shield_rounded,
          minutes: 10,
          intelligence: 1,
        ),
      ],
    ),
    'bank_queue.png': const PropFeature(
      key: 'bank_queue.png',
      title: 'Queue Rope',
      subtitle: 'First Bank',
      tagline: 'A polite zigzag toward the teller.',
      intro:
          'The queue rope loops back and forth across the marble floor. A '
          'few people wait, shuffling slips of paper.',
      icon: Icons.people_alt_rounded,
      actions: [
        VenueAction(
          id: 'wait_line',
          label: 'Wait in line patiently',
          detail: 'The line barely moves. Classic.',
          blurb: 'You wait without sighing once. Charm +1.',
          icon: Icons.hourglass_bottom_rounded,
          minutes: 20,
          energyDelta: -2,
          charm: 1,
        ),
        VenueAction(
          id: 'deposit_slip',
          label: 'Fill out a deposit slip',
          detail: 'Account number, amount, date.',
          blurb:
              'You fill the form neatly and check it once. '
              'Intelligence +1.',
          icon: Icons.receipt_long_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        VenueAction(
          id: 'chat_queue',
          label: 'Chat with the person ahead',
          detail: 'A quick hello goes a long way.',
          blurb: 'You share a laugh about the slow line. Charm +1, Mood +1.',
          icon: Icons.forum_rounded,
          minutes: 10,
          charm: 1,
          happiness: 1,
        ),
      ],
    ),
    'mall_gadgets.png': const PropFeature(
      key: 'mall_gadgets.png',
      title: 'Gadget Shop',
      subtitle: 'Atrium level · Grand Mall',
      tagline: 'Phones and consoles under bright glass.',
      intro:
          'A wall of screens glows behind the counter. A demo console is '
          'switched on, inviting a quick round.',
      icon: Icons.devices_rounded,
      actions: [
        VenueAction(
          id: 'demo_console',
          label: 'Play the demo console',
          detail: 'One round while nobody is waiting.',
          blurb: 'You beat the demo level on the first try. Mood +2.',
          icon: Icons.sports_esports_rounded,
          minutes: 15,
          happiness: 2,
        ),
        VenueAction(
          id: 'compare_phones',
          label: 'Compare the new phones',
          detail: 'Cameras, batteries, and price tags.',
          blurb:
              'You learn which one has the best battery. '
              'Intelligence +1.',
          icon: Icons.smartphone_rounded,
          minutes: 15,
          intelligence: 1,
        ),
        VenueAction(
          id: 'gadget_raffle',
          label: 'Enter the store raffle',
          detail: 'One ticket, fingers crossed.',
          blurb: 'You drop your ticket in the box. Mood +1.',
          icon: Icons.confirmation_number_rounded,
          moneyCost: 10,
          minutes: 5,
          happiness: 1,
        ),
      ],
    ),
    'mall_fashion.png': const PropFeature(
      key: 'mall_fashion.png',
      title: 'Fashion Boutique',
      subtitle: 'Atrium level · Grand Mall',
      tagline: 'This season in a hundred colours.',
      intro:
          'Racks of fresh styles curve around a mirror. A clerk folds a '
          'scarf and looks up with a smile.',
      icon: Icons.checkroom_rounded,
      actions: [
        VenueAction(
          id: 'try_styles',
          label: 'Try on the new styles',
          detail: 'One armful of outfits, one mirror.',
          blurb: 'You find a jacket that fits just right. Charm +2.',
          icon: Icons.style_rounded,
          minutes: 20,
          energyDelta: -3,
          charm: 2,
        ),
        VenueAction(
          id: 'clerk_advice',
          label: 'Ask the clerk for advice',
          detail: 'She has a good eye for colour.',
          blurb:
              'She suggests a combination you never tried. '
              'Charm +1, Intelligence +1.',
          icon: Icons.face_retouching_natural_rounded,
          minutes: 10,
          charm: 1,
          intelligence: 1,
        ),
        VenueAction(
          id: 'clearance_rack',
          label: 'Browse the clearance rack',
          detail: 'Hidden gems at half the price.',
          blurb: 'You find a warm scarf for a bargain. Mood +1.',
          icon: Icons.local_offer_rounded,
          minutes: 10,
          happiness: 1,
        ),
      ],
    ),
    'repair_workbench.png': const PropFeature(
      key: 'repair_workbench.png',
      title: 'Workbench',
      subtitle: 'Fix-It Repair',
      tagline: 'Wrenches lined up, radio humming.',
      intro:
          'A red tool chest sits open on the bench beside a row of rolled '
          'wrenches. A jar of odd bolts waits at the corner.',
      icon: Icons.handyman_rounded,
      actions: [
        VenueAction(
          id: 'bench_help',
          label: 'Help at the workbench',
          detail: 'Hold this. No, the other end.',
          blurb:
              'You pass tools and sweep up metal shavings. '
              'Strength +1, +₱40, Energy -8.',
          icon: Icons.construction_rounded,
          minutes: 45,
          energyDelta: -8,
          strength: 1,
          moneyGain: 40,
          dailyCounter: 'repair_tips',
        ),
        VenueAction(
          id: 'bench_torque',
          label: 'Check bolts and tighten them',
          detail: 'A torque wrench and a steady hand.',
          blurb: 'Every bolt seats with a satisfying click. Strength +1.',
          icon: Icons.build_rounded,
          minutes: 15,
          energyDelta: -4,
          strength: 1,
        ),
        VenueAction(
          id: 'bench_manual',
          label: 'Read the service manual',
          detail: 'Diagrams for every gear.',
          blurb: 'You study the exploded view of a hub gear. Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 15,
          intelligence: 1,
        ),
      ],
    ),
    'repair_cat.png': const PropFeature(
      key: 'repair_cat.png',
      title: 'Shop Cat',
      subtitle: 'Fix-It Repair',
      tagline: 'Asleep on the warm tires.',
      intro:
          'A grey cat is curled up on a tire in the corner. One ear turns '
          'toward you, but the eyes stay shut.',
      icon: Icons.pets_rounded,
      actions: [
        VenueAction(
          id: 'cat_pet',
          label: 'Pet the shop cat',
          detail: 'Scratch behind one ear.',
          blurb:
              'The cat purrs like a tiny engine and leans into your hand. '
              'Mood +1.',
          icon: Icons.favorite_rounded,
          minutes: 5,
          happiness: 1,
          oncePerDay: true,
          onceMessage:
              'The cat has had enough petting for today. It flips its tail '
              'and goes back to sleep.',
        ),
        VenueAction(
          id: 'cat_watch',
          label: 'Watch the cat sleep',
          detail: 'It twitches a whisker at some dream.',
          blurb: 'You stand quietly for a moment. The shop feels calmer.',
          icon: Icons.hotel_rounded,
          minutes: 5,
        ),
      ],
    ),
    'repair_bell_wall.png': const PropFeature(
      key: 'repair_bell_wall.png',
      title: 'Bell Wall',
      subtitle: 'Fix-It Repair',
      tagline: 'Second-hand bells, each with a different voice.',
      intro:
          'A board of old bike bells hangs above the stand. Brass, chrome, '
          'and one painted red.',
      icon: Icons.notifications_active_rounded,
      actions: [
        VenueAction(
          id: 'bell_ring',
          label: 'Ring every bell on the wall',
          detail: 'A tiny, terrible concert.',
          blurb: 'Ding, ding, clonk. The cat opens one eye. Mood +1, Charm +1.',
          icon: Icons.music_note_rounded,
          minutes: 5,
          happiness: 1,
          charm: 1,
          oncePerDay: true,
          onceMessage:
              'You have rung enough bells for today. The shop has voted.',
        ),
        VenueAction(
          id: 'bell_pick',
          label: 'Pick out a favourite bell',
          detail: 'For next time.',
          blurb: 'You decide the brass one sounds the friendliest.',
          icon: Icons.star_outline_rounded,
          minutes: 2,
        ),
      ],
    ),
    'repair_bike.png': const PropFeature(
      key: 'repair_bike.png',
      title: 'Repair Bike',
      subtitle: 'Fix-It Repair',
      tagline: 'Up on the stand with its wheel off.',
      intro:
          'A sturdy bicycle waits on the repair stand. The chain hangs '
          'clean and oiled, and a wrench rests on the floor.',
      icon: Icons.pedal_bike_rounded,
      actions: [
        VenueAction(
          id: 'patch_tyre',
          label: 'Learn to patch a flat tyre',
          detail: 'The mechanic talks you through it.',
          blurb:
              'You find the leak and seal it yourself. '
              'Intelligence +1, Strength +1.',
          icon: Icons.build_rounded,
          minutes: 25,
          energyDelta: -5,
          intelligence: 1,
          strength: 1,
        ),
        VenueAction(
          id: 'test_ride',
          label: 'Test-ride the repaired bike',
          detail: 'Just around the block.',
          blurb: 'The brakes bite cleanly and the gears click. Mood +2.',
          icon: Icons.directions_bike_rounded,
          minutes: 10,
          happiness: 2,
          charm: 1,
        ),
        VenueAction(
          id: 'polish_frame',
          label: 'Polish the frame',
          detail: 'A little elbow grease earns a little pay.',
          blurb: 'You buff the paint until it gleams. +₱10, Strength +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 15,
          energyDelta: -4,
          moneyGain: 10,
          strength: 1,
        ),
      ],
    ),
    'repair_spares.png': const PropFeature(
      key: 'repair_spares.png',
      title: 'Spare Parts',
      subtitle: 'Fix-It Repair',
      tagline: 'Chains, bells, and one very old horn.',
      intro:
          'Shelves of labelled bins hold chains, brake pads and a box of '
          'mismatched bells.',
      icon: Icons.settings_rounded,
      actions: [
        VenueAction(
          id: 'sort_parts',
          label: 'Sort the spare-parts bins',
          detail: 'Every bolt back in its place.',
          blurb:
              'The mechanic pays you for the help. +₱25, '
              'Intelligence +1.',
          icon: Icons.category_rounded,
          minutes: 20,
          energyDelta: -6,
          moneyGain: 25,
          intelligence: 1,
        ),
        VenueAction(
          id: 'buy_bell',
          label: 'Buy a new bike bell',
          detail: 'It rings like a tiny doorbell.',
          blurb:
              'You clip the bell onto your bike and give it a ring. '
              'Mood +1.',
          icon: Icons.notifications_active_rounded,
          moneyCost: 35,
          minutes: 5,
          happiness: 1,
          setFlag: 'bike_bell',
        ),
        VenueAction(
          id: 'read_manual',
          label: 'Study the repair manual',
          detail: 'Diagrams for every gear.',
          blurb:
              'You finally understand how derailleurs work. '
              'Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 15,
          intelligence: 1,
        ),
      ],
    ),
    'repair_compressor.png': const PropFeature(
      key: 'repair_compressor.png',
      title: 'Air Compressor',
      subtitle: 'Fix-It Repair',
      tagline: 'A tank on wheels with a hose like a snake.',
      intro:
          'The green compressor hums beside the workshop wall. The gauge '
          'sits in the green band, and the hose curls over a hook.',
      icon: Icons.air_rounded,
      actions: [
        VenueAction(
          id: 'compressor_fill',
          label: 'Fill a customer’s tire',
          detail: 'Hold the nozzle to the valve and watch the gauge.',
          blurb:
              'The tire firms up and the gauge hits 40 psi. '
              '+₱15, Strength +1.',
          icon: Icons.tire_repair_rounded,
          minutes: 10,
          energyDelta: -3,
          strength: 1,
          moneyGain: 15,
          dailyCounter: 'repair_tips',
        ),
        VenueAction(
          id: 'compressor_blow',
          label: 'Blow dust off the workbench',
          detail: 'A quick blast from the nozzle.',
          blurb:
              'Sawdust and metal grit scatter off the bench. '
              'The shop looks brighter. Mood +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 5,
          energyDelta: -1,
          happiness: 1,
        ),
        VenueAction(
          id: 'compressor_gauge',
          label: 'Check the tank pressure',
          detail: 'Read the gauge and the safety tag.',
          blurb:
              'The gauge is steady and the safety valve is clear. '
              'You write down the reading.',
          icon: Icons.speed_rounded,
          minutes: 2,
        ),
      ],
    ),
    'repair_oil_drum.png': const PropFeature(
      key: 'repair_oil_drum.png',
      title: 'Oil Drum',
      subtitle: 'Fix-It Repair',
      tagline: 'Motor oil and a grease-pencil warning.',
      intro:
          'A steel drum of motor oil stands in the corner. The lid reads '
          '"DO NOT OPEN" in grease pencil, and the drain tap below is shut '
          'tight.',
      icon: Icons.opacity_rounded,
      actions: [
        VenueAction(
          id: 'oil_check',
          label: 'Check the drum for leaks',
          detail: 'A slow walk around the steel with a rag.',
          blurb:
              'The seams are dry and the level strip reads half full. '
              'You wipe your hands.',
          icon: Icons.opacity_rounded,
          minutes: 5,
          energyDelta: -1,
        ),
        VenueAction(
          id: 'oil_warn',
          label: 'Read the grease-pencil warning',
          detail: '"DO NOT OPEN" — there must be a reason.',
          blurb:
              'The note warns about fumes. You take a step back and leave '
              'the lid alone.',
          icon: Icons.warning_amber_rounded,
          minutes: 2,
        ),
        VenueAction(
          id: 'oil_move',
          label: 'Help roll the spare drum to the back',
          detail: 'A second sealed drum waits by the door.',
          blurb:
              'You tilt and roll the heavy drum to the back room. '
              '+₱20, Strength +1.',
          icon: Icons.construction_rounded,
          minutes: 20,
          energyDelta: -6,
          strength: 1,
          moneyGain: 20,
          dailyCounter: 'repair_tips',
        ),
      ],
    ),
    'repair_shelves.png': const PropFeature(
      key: 'repair_shelves.png',
      title: 'Steel Shelves',
      subtitle: 'Fix-It Repair',
      tagline: 'Labelled bins from brake pads to odd nuts.',
      intro:
          'A tall steel shelf holds labelled bins: brake pads, cables, bells '
          'and a box of mismatched nuts and bolts. A clipboard hangs from a '
          'hook.',
      icon: Icons.inventory_2_rounded,
      actions: [
        VenueAction(
          id: 'shelves_organise',
          label: 'Organise the labelled bins',
          detail: 'Brake pads with brake pads, bells with bells.',
          blurb:
              'Every bin lines up again and the shelf looks sharp. '
              '+₱20, Intelligence +1.',
          icon: Icons.category_rounded,
          minutes: 20,
          energyDelta: -6,
          moneyGain: 20,
          intelligence: 1,
          dailyCounter: 'repair_tips',
        ),
        VenueAction(
          id: 'shelves_stock',
          label: 'Count the stock on the clipboard',
          detail: 'Ticks, numbers, and one mystery box.',
          blurb:
              'You mark the list and notice what is running low. '
              'Intelligence +1.',
          icon: Icons.fact_check_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        VenueAction(
          id: 'shelves_hunt',
          label: 'Search for a rare part',
          detail: 'Maybe the mismatched box hides a gem.',
          blurb: 'You find a brass bell that still rings true. Mood +1.',
          icon: Icons.search_rounded,
          minutes: 10,
          energyDelta: -2,
          happiness: 1,
        ),
      ],
    ),
    'repair_tire_rack.png': const PropFeature(
      key: 'repair_tire_rack.png',
      title: 'Tire Rack',
      subtitle: 'Fix-It Repair',
      tagline: 'Rubber stacked and sorted by size.',
      intro:
          'A rack of tires leans against the bike bay wall. The rubber smells '
          'of the road, and the top row is dusty.',
      icon: Icons.tire_repair_rounded,
      actions: [
        VenueAction(
          id: 'tires_sort',
          label: 'Sort the tires by size',
          detail: 'Small to large, road to off-road.',
          blurb:
              'You restack the rack from smallest to largest. '
              '+₱15, Strength +1.',
          icon: Icons.sort_rounded,
          minutes: 15,
          energyDelta: -5,
          moneyGain: 15,
          strength: 1,
          dailyCounter: 'repair_tips',
        ),
        VenueAction(
          id: 'tires_check',
          label: 'Check the treads for wear',
          detail: 'Run a thumb over each tire.',
          blurb:
              'You set two worn tires aside for the scrap pile. '
              'Intelligence +1.',
          icon: Icons.tire_repair_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        VenueAction(
          id: 'tires_steady',
          label: 'Wedge the rack steady',
          detail: 'It wobbles when the bay door opens.',
          blurb: 'You wedge the rack still so it stops rattling. Strength +1.',
          icon: Icons.handyman_rounded,
          minutes: 10,
          energyDelta: -3,
          strength: 1,
        ),
      ],
    ),
    'repair_pump.png': const PropFeature(
      key: 'repair_pump.png',
      title: 'Floor Pump',
      subtitle: 'Fix-It Repair',
      tagline: 'A red pump with a needle at 40 psi.',
      intro:
          'A red floor pump stands by the bike bay. The gauge needle points '
          'at 40 psi and the hose is looped over the handle.',
      icon: Icons.air_rounded,
      actions: [
        VenueAction(
          id: 'pump_tire',
          label: 'Pump up a flat tire',
          detail: 'A steady rhythm on the handle.',
          blurb:
              'The tire rounds out and the needle climbs to 40 psi. '
              '+₱10, Strength +1.',
          icon: Icons.tire_repair_rounded,
          minutes: 10,
          energyDelta: -3,
          strength: 1,
          moneyGain: 10,
          dailyCounter: 'repair_tips',
        ),
        VenueAction(
          id: 'pump_gauge',
          label: 'Check the gauge',
          detail: 'Read the needle on the dial.',
          blurb: 'The needle holds steady at 40 psi. Everything looks right.',
          icon: Icons.speed_rounded,
          minutes: 2,
        ),
        VenueAction(
          id: 'pump_practice',
          label: 'Practice a quick tire change',
          detail: 'Off, patch, back on, all against the clock.',
          blurb:
              'You beat your own time and get the tire on clean. '
              'Intelligence +1.',
          icon: Icons.timer_rounded,
          minutes: 15,
          energyDelta: -4,
          intelligence: 1,
        ),
      ],
    ),
    'bookstore_display_table.png': const PropFeature(
      key: 'bookstore_display_table.png',
      title: 'New Arrivals Table',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'Fresh hardcovers, spines still crisp.',
      intro:
          'A low wooden table is stacked with this week’s new hardcovers. '
          'A small tent card reads: “New arrivals — take a peek.”',
      icon: Icons.fiber_new_rounded,
      actions: [
        VenueAction(
          id: 'browse_new_arrivals',
          label: 'Browse the new arrivals',
          detail: 'Three books, three back covers.',
          blurb:
              'You turn the books over and read the blurbs. One is about '
              'a lighthouse. Mood +1.',
          icon: Icons.menu_book_rounded,
          minutes: 10,
          energyDelta: -2,
          happiness: 1,
        ),
        VenueAction(
          id: 'read_first_page',
          label: 'Read the first page of a novel',
          detail: 'Standing up, like everyone else.',
          blurb:
              'The opening line hooks you right away. You finish the page '
              'without noticing. Intelligence +1, Mood +1.',
          icon: Icons.chrome_reader_mode_rounded,
          minutes: 15,
          energyDelta: -2,
          intelligence: 1,
          happiness: 1,
        ),
        VenueAction(
          id: 'buy_hardcover',
          label: 'Buy a new hardcover',
          detail: 'The lighthouse one.',
          blurb:
              'You tuck the novel under your arm and promise to start it '
              'tonight. Mood +2.',
          icon: Icons.shopping_bag_rounded,
          moneyCost: 60,
          minutes: 5,
          happiness: 2,
          setFlag: 'bought_novel',
        ),
      ],
    ),
    'bookstore_magazine_rack.png': const PropFeature(
      key: 'bookstore_magazine_rack.png',
      title: 'Magazine Rack',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'Covers bright enough to call you over.',
      intro:
          'A wooden rack holds a spread of magazines: comics, cooking, cars '
          'and a monthly about hiking trails. Most of them lean a little.',
      icon: Icons.newspaper_rounded,
      actions: [
        VenueAction(
          id: 'flip_magazines',
          label: 'Flip through the magazines',
          detail: 'Just looking for one good cover.',
          blurb: 'You leaf through three magazines in a row. Mood +1.',
          icon: Icons.auto_stories_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        VenueAction(
          id: 'read_trail_article',
          label: 'Read an article on hiking trails',
          detail: 'A ridge, a waterfall, a long weekend.',
          blurb:
              'You memorize the trail names and the best season to go. '
              'Intelligence +1, Mood +1.',
          icon: Icons.terrain_rounded,
          minutes: 15,
          energyDelta: -2,
          intelligence: 1,
          happiness: 1,
        ),
        VenueAction(
          id: 'buy_magazine',
          label: 'Buy an issue',
          detail: 'The hiking one, to keep.',
          blurb: 'You roll it under your arm with a smile. Mood +1.',
          icon: Icons.shopping_bag_rounded,
          moneyCost: 25,
          minutes: 5,
          happiness: 1,
          setFlag: 'bought_magazine',
        ),
      ],
    ),
    'bookstore_study_desk.png': const PropFeature(
      key: 'bookstore_study_desk.png',
      title: 'Study Desk',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'A lamp, a notebook, and quiet.',
      intro:
          'A wooden study desk sits under a green desk lamp. An open '
          'textbook, a pencil and a page of notes wait for the next reader.',
      icon: Icons.desk_rounded,
      actions: [
        VenueAction(
          id: 'desk_study',
          label: 'Study at the desk for a while',
          detail: 'The shop hums quietly around you.',
          blurb:
              'You work through a whole chapter under the lamp. '
              'Education +1, Intelligence +1.',
          icon: Icons.school_rounded,
          minutes: 45,
          energyDelta: -8,
          education: 1,
          intelligence: 1,
        ),
        VenueAction(
          id: 'desk_practice',
          label: 'Work through practice problems',
          detail: 'Six problems, one pencil.',
          blurb: 'You check every answer twice. Intelligence +1.',
          icon: Icons.calculate_rounded,
          minutes: 25,
          energyDelta: -5,
          intelligence: 1,
        ),
        VenueAction(
          id: 'desk_notes',
          label: 'Copy neat notes into your notebook',
          detail: 'Tidy lines, clear headings.',
          blurb: 'Your notes look ready for exam week. Education +1.',
          icon: Icons.edit_note_rounded,
          minutes: 15,
          energyDelta: -2,
          education: 1,
        ),
      ],
    ),
    'bookstore_stationery.png': const PropFeature(
      key: 'bookstore_stationery.png',
      title: 'Stationery Shelf',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'Notebooks, pens, and a wall of colour.',
      intro:
          'A small wooden shelf holds stacks of notebooks, pen cups full of '
          'pens and pencils, rolls of wrapping paper and a tray of bookmarks.',
      icon: Icons.edit_rounded,
      actions: [
        VenueAction(
          id: 'stationery_notebook',
          label: 'Buy a fresh notebook',
          detail: 'Blank pages are a kind of promise.',
          blurb: 'You pick a green one and test the spine. +1 Notebook.',
          icon: Icons.edit_note_rounded,
          moneyCost: 20,
          minutes: 5,
          happiness: 1,
          itemId: 'notebook',
          itemCount: 1,
        ),
        VenueAction(
          id: 'stationery_test_pens',
          label: 'Test the pens on the notepad',
          detail: 'Scribbles, loops, one very small house.',
          blurb: 'The blue one writes like butter. You leave it on the shelf.',
          icon: Icons.draw_rounded,
          minutes: 5,
          happiness: 1,
        ),
        VenueAction(
          id: 'stationery_bookmark',
          label: 'Buy a bookmark',
          detail: 'Pressed flowers under a glossy strip.',
          blurb: 'You slip the bookmark into your pocket. Mood +1.',
          icon: Icons.bookmark_rounded,
          moneyCost: 10,
          minutes: 5,
          happiness: 1,
          setFlag: 'bought_bookmark',
        ),
      ],
    ),
    'bookstore_cat.png': const PropFeature(
      key: 'bookstore_cat.png',
      title: 'Bookshop Cat',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'Asleep on a warm stack of books.',
      intro:
          'A grey tabby is curled up on a stack of three hardcovers. One '
          'ear turns toward you, but the eyes stay shut.',
      icon: Icons.pets_rounded,
      actions: [
        VenueAction(
          id: 'shopcat_pet',
          label: 'Pet the bookshop cat',
          detail: 'Scratch behind one ear.',
          blurb:
              'The cat purrs like a tiny engine and leans into your hand. '
              'Mood +1.',
          icon: Icons.favorite_rounded,
          minutes: 5,
          happiness: 1,
          oncePerDay: true,
          onceMessage:
              'The cat has had enough petting for today. It tucks its nose '
              'under a paw and goes back to sleep.',
        ),
        VenueAction(
          id: 'shopcat_watch',
          label: 'Watch the cat sleep',
          detail: 'It twitches a whisker at some dream.',
          blurb: 'You stand quietly for a moment. The shop feels calmer.',
          icon: Icons.hotel_rounded,
          minutes: 5,
        ),
        VenueAction(
          id: 'shopcat_read',
          label: 'Read a few pages beside the cat',
          detail: 'Quiet company, soft purring.',
          blurb: 'You read two pages while the cat snores beside you. Mood +2.',
          icon: Icons.menu_book_rounded,
          minutes: 20,
          energyDelta: -2,
          happiness: 2,
        ),
      ],
    ),
    'bookstore_manga.png': const PropFeature(
      key: 'bookstore_manga.png',
      title: 'Manga Shelf',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'Well-thumbed volumes in long rows.',
      intro:
          'Rows of manga fill the shelf, spines bright and slightly faded. '
          'A reading stool waits at the end of the aisle.',
      icon: Icons.auto_stories_rounded,
      actions: [
        VenueAction(
          id: 'read_chapter',
          label: 'Read a manga chapter',
          detail: 'You will stop after one chapter. Sure.',
          blurb: 'One chapter turns into three. Mood +2.',
          icon: Icons.menu_book_rounded,
          minutes: 20,
          energyDelta: -2,
          happiness: 2,
        ),
        VenueAction(
          id: 'buy_manga',
          label: 'Buy the newest volume',
          detail: 'A fresh copy off the top shelf.',
          blurb: 'You leave with the newest volume under your arm. Mood +3.',
          icon: Icons.shopping_bag_rounded,
          moneyCost: 50,
          minutes: 5,
          happiness: 3,
          setFlag: 'bought_manga',
        ),
        VenueAction(
          id: 'recommend_series',
          label: 'Recommend a series to a shopper',
          detail: 'You know just the one.',
          blurb: 'The shopper lights up and takes your pick. Charm +1.',
          icon: Icons.thumb_up_rounded,
          minutes: 10,
          charm: 1,
        ),
      ],
    ),
    'bookstore_study.png': const PropFeature(
      key: 'bookstore_study.png',
      title: 'Study Guides',
      subtitle: 'Paper & ink · Book Store',
      tagline: 'Algebra guides, slightly cheaper than school.',
      intro:
          'A tidy shelf of study guides and workbooks. Somebody has '
          'already written notes in one of them.',
      icon: Icons.menu_book_rounded,
      actions: [
        VenueAction(
          id: 'study_guide',
          label: 'Work through a study guide',
          detail: 'The answers are in the back. You do not look.',
          blurb:
              'Two chapters, one highlighter. Education +1, '
              'Intelligence +1.',
          icon: Icons.school_rounded,
          minutes: 45,
          energyDelta: -8,
          education: 1,
          intelligence: 1,
        ),
        VenueAction(
          id: 'buy_workbook',
          label: 'Buy a fresh workbook',
          detail: 'Blank pages are a kind of promise.',
          blurb: 'You pick a green one. +1 Notebook.',
          icon: Icons.edit_note_rounded,
          moneyCost: 45,
          minutes: 5,
          itemId: 'notebook',
          itemCount: 1,
        ),
        VenueAction(
          id: 'flashcards',
          label: 'Quiz yourself with flashcards',
          detail: 'Ten cards, no peeking.',
          blurb: 'You get eight out of ten right. Intelligence +1.',
          icon: Icons.style_rounded,
          minutes: 15,
          energyDelta: -2,
          intelligence: 1,
        ),
      ],
    ),
    'supermarket_produce.png': const PropFeature(
      key: 'supermarket_produce.png',
      title: 'Produce Aisle',
      subtitle: 'Aisle 4 · Super Market',
      tagline: 'Fresh fruit stacked in bright rows.',
      intro:
          'Misters keep the vegetables crisp under the bright lights. A '
          'sample tray sits at the corner of the display.',
      icon: Icons.eco_rounded,
      actions: [
        VenueAction(
          id: 'buy_produce',
          label: 'Buy fresh vegetables',
          detail: 'Crisp greens and ripe tomatoes.',
          blurb: 'You pick the best of the display. +1 Vegetables.',
          icon: Icons.shopping_basket_rounded,
          moneyCost: 20,
          minutes: 5,
          itemId: 'vegetables',
          itemCount: 1,
          health: 1,
        ),
        VenueAction(
          id: 'pick_produce',
          label: 'Pick the ripest tomatoes',
          detail: 'Soft, bright, and sweet.',
          blurb:
              'You learn the trick of checking the stem. '
              'Intelligence +1.',
          icon: Icons.visibility_rounded,
          minutes: 10,
          intelligence: 1,
          happiness: 1,
        ),
        VenueAction(
          id: 'produce_sample',
          label: 'Try a free fruit sample',
          detail: 'One thin slice on a toothpick.',
          blurb: 'It is sweet and cold. Energy +2, Mood +1.',
          icon: Icons.icecream_rounded,
          minutes: 5,
          energyDelta: 2,
          happiness: 1,
        ),
      ],
    ),
    'supermarket_freezer.png': const PropFeature(
      key: 'supermarket_freezer.png',
      title: 'Freezer Aisle',
      subtitle: 'Aisle 4 · Super Market',
      tagline: 'Arctic air and rows of ice cream.',
      intro:
          'The freezer door fogs over when you pull it open. Cold air '
          'spills around your shoes.',
      icon: Icons.ac_unit_rounded,
      actions: [
        VenueAction(
          id: 'buy_ice_cream',
          label: 'Buy an ice cream bar',
          detail: 'Something chocolate-coated.',
          blurb: 'You eat it before it melts. Energy +4, Mood +2.',
          icon: Icons.icecream_rounded,
          moneyCost: 25,
          minutes: 5,
          energyDelta: 4,
          happiness: 2,
        ),
        VenueAction(
          id: 'cool_off',
          label: 'Cool off by the freezer',
          detail: 'The best free air conditioning in town.',
          blurb:
              'You stand in the cold aisle until you feel refreshed. '
              'Energy +5.',
          icon: Icons.air_rounded,
          minutes: 10,
          energyDelta: 5,
        ),
        VenueAction(
          id: 'browse_frozen',
          label: 'Browse the frozen dinners',
          detail: 'So many boxes, so little freezer space.',
          blurb:
              'You plan three dinners you will probably not cook. '
              'Mood +1.',
          icon: Icons.kitchen_rounded,
          minutes: 10,
          happiness: 1,
        ),
      ],
    ),
    'hospital_exam.png': const PropFeature(
      key: 'hospital_exam.png',
      title: 'Exam Room',
      subtitle: 'Outpatient wing · Hospital',
      tagline: 'A stethoscope and a very calm doctor.',
      intro:
          'The exam room is clean and quiet. A blood-pressure cuff hangs '
          'beside the door, and posters explain everything.',
      icon: Icons.medical_services_rounded,
      actions: [
        VenueAction(
          id: 'ask_doctor',
          label: 'Ask the doctor a question',
          detail: 'About that cough you keep ignoring.',
          blurb:
              'The doctor answers patiently and writes a note. '
              'Health +2, Intelligence +1.',
          icon: Icons.question_answer_rounded,
          moneyCost: 50,
          minutes: 20,
          health: 2,
          intelligence: 1,
        ),
        VenueAction(
          id: 'check_bp',
          label: 'Check your blood pressure',
          detail: 'One quiet minute with the cuff.',
          blurb: 'The reading is normal. Health +1.',
          icon: Icons.monitor_heart_rounded,
          minutes: 10,
          health: 1,
        ),
        VenueAction(
          id: 'read_posters',
          label: 'Read the health posters',
          detail: 'Sleep, water, and less screen time.',
          blurb: 'You learn a thing or two. Intelligence +1.',
          icon: Icons.info_rounded,
          minutes: 10,
          intelligence: 1,
        ),
      ],
    ),
    'hospital_beds.png': const PropFeature(
      key: 'hospital_beds.png',
      title: 'Ward Bed',
      subtitle: 'Outpatient wing · Hospital',
      tagline: 'Neat rows of clean white beds.',
      intro:
          'Fresh sheets, a soft pillow and a curtain that pulls around the '
          'bed. Everything smells like soap.',
      icon: Icons.bed_rounded,
      actions: [
        VenueAction(
          id: 'ward_rest',
          label: 'Rest in the ward bed',
          detail: 'Clean sheets and no noise.',
          blurb:
              'You doze off for a while and wake up steadier. '
              'Energy +20, Health +2.',
          icon: Icons.hotel_rounded,
          minutes: 45,
          energyDelta: 20,
          health: 2,
        ),
        VenueAction(
          id: 'fold_linen',
          label: 'Fold fresh linen',
          detail: 'Corner, corner, fold, stack.',
          blurb: 'The nurse thanks you for the help. Charm +1, Mood +1.',
          icon: Icons.layers_rounded,
          minutes: 25,
          energyDelta: -5,
          charm: 1,
          happiness: 1,
        ),
        VenueAction(
          id: 'tidy_recovery',
          label: 'Tidy the recovery room',
          detail: 'Straighten the blankets, open the blinds.',
          blurb: 'The room feels brighter when you finish. Charm +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 15,
          energyDelta: -4,
          charm: 1,
        ),
      ],
    ),
    'hospital_pharmacy.png': const PropFeature(
      key: 'hospital_pharmacy.png',
      title: 'Pharmacy Window',
      subtitle: 'Outpatient wing · Hospital',
      tagline: 'Vitamins behind glass and a neat counter.',
      intro:
          'The pharmacist looks up from the counter. Shelves behind her '
          'are labelled in small, careful print.',
      icon: Icons.medication_rounded,
      actions: [
        VenueAction(
          id: 'buy_medicine',
          label: 'Buy medicine',
          detail: 'For headaches, colds, and long days.',
          blurb: 'The pharmacist hands over a small box. +1 Medicine.',
          icon: Icons.medication_rounded,
          moneyCost: 120,
          minutes: 5,
          itemId: 'medicine',
          itemCount: 1,
        ),
        VenueAction(
          id: 'ask_vitamins',
          label: 'Ask about vitamins',
          detail: 'Which ones actually help?',
          blurb: 'She suggests one simple bottle. Health +1.',
          icon: Icons.info_rounded,
          minutes: 10,
          intelligence: 1,
          health: 1,
        ),
        VenueAction(
          id: 'buy_bandages',
          label: 'Buy a box of bandages',
          detail: 'Good for scrapes and small mistakes.',
          blurb: 'You stick one on a paper cut right away. Health +2.',
          icon: Icons.healing_rounded,
          moneyCost: 30,
          minutes: 5,
          health: 2,
        ),
      ],
    ),
    'restaurant_table.png': const PropFeature(
      key: 'restaurant_table.png',
      title: 'Restaurant Table',
      subtitle: 'Table for one · Restaurant',
      tagline: 'Set for two with a leaning candle.',
      intro:
          'A warm table by the window. The glasses are polished and a '
          'napkin is folded into a neat triangle.',
      icon: Icons.table_restaurant_rounded,
      actions: [
        VenueAction(
          id: 'set_table',
          label: 'Set the table for dinner service',
          detail: 'Plates, forks, and a folded napkin.',
          blurb: 'The owner slips you a note for the help. +₱20, Charm +1.',
          icon: Icons.restaurant_rounded,
          minutes: 20,
          energyDelta: -5,
          moneyGain: 20,
          charm: 1,
        ),
        VenueAction(
          id: 'people_watch',
          label: 'People-watch by the window',
          detail: 'Couples, families, and one very hungry cat.',
          blurb:
              'You watch the street over a glass of water. '
              'Energy +3, Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 15,
          energyDelta: 3,
          happiness: 1,
        ),
        VenueAction(
          id: 'fold_napkins',
          label: 'Fold napkins',
          detail: 'Swans are harder than they look.',
          blurb:
              'You fold a tidy stack and earn a small tip. +₱10, '
              'Charm +1.',
          icon: Icons.layers_rounded,
          minutes: 15,
          energyDelta: -2,
          moneyGain: 10,
          charm: 1,
        ),
      ],
    ),
    'pizzahut_booth.png': const PropFeature(
      key: 'pizzahut_booth.png',
      title: 'Red Vinyl Booth',
      subtitle: 'Booth nook · Pizza Hut',
      tagline: 'A warm seat with a view of the oven.',
      intro:
          'A red vinyl booth with a scrubbed table and a salt shaker. The '
          'oven glows orange behind the counter and the room smells of '
          'oregano.',
      icon: Icons.weekend_rounded,
      actions: [
        VenueAction(
          id: 'booth_tidy',
          label: 'Tidy the red booth',
          detail: 'Fluff the cushions and wipe the table.',
          blurb:
              'The booth looks ready for the next family. The server smiles. '
              'Charm +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 10,
          energyDelta: -2,
          charm: 1,
          oncePerDay: true,
          onceMessage: 'The booth is already tidy today.',
        ),
        VenueAction(
          id: 'booth_people_watch',
          label: 'People-watch by the window',
          detail: 'Families, riders, and the evening rush.',
          blurb: 'You watch the room over a cold drink. Energy +4, Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 15,
          energyDelta: 4,
          happiness: 1,
        ),
        VenueAction(
          id: 'booth_history_card',
          label: 'Read the pizza history card',
          detail: 'A little card tucked behind the salt shaker.',
          blurb: 'You learn where the Margherita began. Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 5,
          intelligence: 1,
        ),
      ],
    ),
    'laundry_washers.png': const PropFeature(
      key: 'laundry_washers.png',
      title: 'Washing Machines',
      subtitle: 'Spin cycle · Laundry Shop',
      tagline: 'Hypnotic spinning drums.',
      intro:
          'A row of front-loading washers turns in different rhythms. '
          'Warm steam curls out of the open door.',
      icon: Icons.local_laundry_service_rounded,
      actions: [
        VenueAction(
          id: 'load_wash',
          label: 'Load a wash',
          detail: 'A fresh start, by the kilo.',
          blurb: 'Your clothes come out warm and clean. Charm +1.',
          icon: Icons.local_laundry_service_rounded,
          moneyCost: 30,
          minutes: 30,
          charm: 1,
        ),
        VenueAction(
          id: 'scrub_stain',
          label: 'Scrub a tough stain',
          detail: 'Elbow grease and cold water.',
          blurb: 'The stain gives up after five minutes. Strength +1.',
          icon: Icons.wash_rounded,
          minutes: 15,
          energyDelta: -4,
          strength: 1,
        ),
        VenueAction(
          id: 'untangle_hose',
          label: 'Untangle the drain hose',
          detail: 'Somebody knotted it again.',
          blurb: 'You sort the hose out in record time. Intelligence +1.',
          icon: Icons.build_rounded,
          minutes: 10,
          energyDelta: -3,
          intelligence: 1,
        ),
      ],
    ),
    'laundry_dryers.png': const PropFeature(
      key: 'laundry_dryers.png',
      title: 'Dryers',
      subtitle: 'Spin cycle · Laundry Shop',
      tagline: 'Warm air and a little lint.',
      intro:
          'The dryers hum and turn. The vent pours warm air into the '
          'room, and a basket of towels waits nearby.',
      icon: Icons.dry_cleaning_rounded,
      actions: [
        VenueAction(
          id: 'warm_up',
          label: 'Warm up by the dryers',
          detail: 'The best free heater in town.',
          blurb:
              'You stand in the warm air until your fingers thaw. '
              'Energy +6, Mood +1.',
          icon: Icons.air_rounded,
          minutes: 15,
          energyDelta: 6,
          happiness: 1,
        ),
        VenueAction(
          id: 'unload_dryers',
          label: 'Unload the dryers',
          detail: 'Warm towels straight into the basket.',
          blurb: 'The owner slides you coins for the help. +₱20.',
          icon: Icons.layers_rounded,
          minutes: 15,
          energyDelta: -4,
          moneyGain: 20,
        ),
        VenueAction(
          id: 'match_socks',
          label: 'Match the lost socks',
          detail: 'A wall of lonely socks.',
          blurb:
              'You reunite three pairs and one very odd glove. '
              'Intelligence +1, Mood +1.',
          icon: Icons.checkroom_rounded,
          minutes: 10,
          intelligence: 1,
          happiness: 1,
        ),
      ],
    ),
    'police_notice.png': const PropFeature(
      key: 'police_notice.png',
      title: 'Notice Board',
      subtitle: 'Front desk · Police Station',
      tagline: 'Lost pets, found bikes, town meetings.',
      intro:
          'The cork board is layered three notices deep. A fresh sheet '
          'about the neighbourhood watch is pinned at the top.',
      icon: Icons.push_pin_rounded,
      actions: [
        VenueAction(
          id: 'read_notices',
          label: 'Read the community notices',
          detail: 'Lost pets, found bikes, event permits.',
          blurb:
              'You memorize the date of the next town meeting. '
              'Intelligence +1.',
          icon: Icons.article_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        VenueAction(
          id: 'join_watch',
          label: 'Sign up for the neighbourhood watch',
          detail: 'A lanyard and a list of phone numbers.',
          blurb: 'You add your name to the sheet. Charm +1, Mood +2.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 15,
          charm: 1,
          happiness: 2,
          setFlag: 'neighborhood_watch',
        ),
        VenueAction(
          id: 'lost_pets',
          label: 'Look for lost pets',
          detail: 'Two cats and a very fast parrot.',
          blurb: 'You keep an eye out on your way home. Mood +1.',
          icon: Icons.pets_rounded,
          minutes: 10,
          happiness: 1,
        ),
      ],
    ),
    'police_cells.png': const PropFeature(
      key: 'police_cells.png',
      title: 'Holding Cells',
      subtitle: 'Front desk · Police Station',
      tagline: 'Empty bunks behind thick bars.',
      intro:
          'The cells are quiet and remarkably clean. A small bench sits '
          'in the corridor, and an officer walks past.',
      icon: Icons.local_police_rounded,
      actions: [
        VenueAction(
          id: 'peek_cell',
          label: 'Peek into the holding cell',
          detail: 'Nothing but a bunk and a scratched wall.',
          blurb: 'You are glad to be on this side of the bars. Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 5,
          happiness: 1,
        ),
        VenueAction(
          id: 'sweep_corridor',
          label: 'Sweep the corridor',
          detail: 'A small favour for the station.',
          blurb:
              'The officer thanks you and slips you a little something. '
              '+₱10, Charm +1.',
          icon: Icons.cleaning_services_rounded,
          minutes: 20,
          energyDelta: -5,
          moneyGain: 10,
          charm: 1,
        ),
        VenueAction(
          id: 'ask_safety',
          label: 'Ask an officer about safety',
          detail: 'Which streets, which hours.',
          blurb:
              'The officer draws a small map on a sticky note. '
              'Intelligence +1, Charm +1.',
          icon: Icons.shield_rounded,
          minutes: 10,
          intelligence: 1,
          charm: 1,
        ),
      ],
    ),
    'computer_pcs.png': const PropFeature(
      key: 'computer_pcs.png',
      title: 'PC Station',
      subtitle: 'Row of monitors · Computer Center',
      tagline: 'Fans humming in a cool blue room.',
      intro:
          'A monitor glows with a blinking cursor. The keyboard is a '
          'little sticky, but the chair is comfortable.',
      icon: Icons.computer_rounded,
      actions: [
        VenueAction(
          id: 'play_pc_game',
          label: 'Play a game on the PC',
          detail: 'One round while nobody is waiting.',
          blurb: 'You beat the high score and stretch your hands. Mood +2.',
          icon: Icons.sports_esports_rounded,
          moneyCost: 15,
          minutes: 30,
          happiness: 2,
        ),
        VenueAction(
          id: 'type_homework',
          label: 'Type up your homework',
          detail: 'Clean margins and a spell-check.',
          blurb:
              'The essay finally looks finished. Education +1, '
              'Intelligence +1.',
          icon: Icons.keyboard_rounded,
          minutes: 30,
          energyDelta: -5,
          education: 1,
          intelligence: 1,
        ),
        VenueAction(
          id: 'check_email',
          label: 'Check your email',
          detail: 'Mostly newsletters, one real message.',
          blurb: 'A friend sends a funny photo. Mood +1.',
          icon: Icons.mail_rounded,
          minutes: 10,
          happiness: 1,
        ),
      ],
    ),
    'amusement_rides.png': const PropFeature(
      key: 'amusement_rides.png',
      title: 'Rides',
      subtitle: 'Midway lights · Amusement Park',
      tagline: 'The coaster rattles overhead.',
      intro:
          'The ferris wheel turns against the sky. From the fence you can '
          'see the coaster climb to its first big drop.',
      icon: Icons.attractions_rounded,
      actions: [
        VenueAction(
          id: 'watch_coaster',
          label: 'Watch the coaster from the fence',
          detail: 'Every car screams at the same corner.',
          blurb: 'You cheer with the riders from the ground. Mood +2.',
          icon: Icons.visibility_rounded,
          minutes: 15,
          happiness: 2,
        ),
        VenueAction(
          id: 'drop_tower',
          label: 'Ride the drop tower',
          detail: 'Up slowly, down fast.',
          blurb:
              'Your stomach stays at the top for a second. Charm +1, '
              'Mood +3.',
          icon: Icons.vertical_align_top_rounded,
          moneyCost: 40,
          minutes: 20,
          energyDelta: -8,
          charm: 1,
          happiness: 3,
        ),
        VenueAction(
          id: 'ride_photo',
          label: 'Buy the ride photo',
          detail: 'The one where your eyes are shut.',
          blurb: 'You laugh at your own face in the frame. Mood +1.',
          icon: Icons.photo_camera_rounded,
          moneyCost: 10,
          minutes: 5,
          happiness: 1,
        ),
      ],
    ),
    'amusement_games.png': const PropFeature(
      key: 'amusement_games.png',
      title: 'Midway Games',
      subtitle: 'Midway lights · Amusement Park',
      tagline: 'Three balls and one smug bottle pyramid.',
      intro:
          'The stall bulbs flash around a row of prizes. The barker grins '
          'and slides three wooden balls toward you.',
      icon: Icons.sports_baseball_rounded,
      actions: [
        VenueAction(
          id: 'bottle_toss',
          label: 'Play the bottle toss',
          detail: 'Three balls, one pyramid.',
          blurb: 'Two bottles wobble and fall. Mood +1.',
          icon: Icons.sports_baseball_rounded,
          moneyCost: 10,
          minutes: 10,
          happiness: 1,
        ),
        VenueAction(
          id: 'ring_toss',
          label: 'Try the ring toss',
          detail: 'So close on the last ring.',
          blurb: 'The final ring lands clean. Mood +2.',
          icon: Icons.radio_button_unchecked_rounded,
          moneyCost: 10,
          minutes: 10,
          happiness: 2,
        ),
        VenueAction(
          id: 'win_plush',
          label: 'Win a plush for a friend',
          detail: 'The giant one at the top.',
          blurb: 'You hand over the plush with a bow. Charm +1, Mood +2.',
          icon: Icons.card_giftcard_rounded,
          moneyCost: 40,
          minutes: 10,
          charm: 1,
          happiness: 2,
        ),
      ],
    ),
    'beach_umbrella.png': const PropFeature(
      key: 'beach_umbrella.png',
      title: 'Beach Umbrella',
      subtitle: 'Low tide · Beach',
      tagline: 'Striped shade and a cool breeze.',
      intro:
          'A wide umbrella leans in the sand with two low chairs under it. '
          'The shade is cool and the waves sound close.',
      icon: Icons.beach_access_rounded,
      actions: [
        VenueAction(
          id: 'shade_rest',
          label: 'Rest in the shade',
          detail: 'Hat over your face, toes in the sand.',
          blurb:
              'The breeze keeps you cool while you doze. '
              'Energy +15, Health +1.',
          icon: Icons.wb_sunny_rounded,
          minutes: 25,
          energyDelta: 15,
          health: 1,
        ),
        VenueAction(
          id: 'cold_drink',
          label: 'Sip a cold drink',
          detail: 'Something sour and full of ice.',
          blurb: 'The cold hits the back of your throat. Energy +6.',
          icon: Icons.local_drink_rounded,
          moneyCost: 20,
          minutes: 10,
          energyDelta: 6,
          happiness: 1,
        ),
        VenueAction(
          id: 'sandcastle',
          label: 'Build a sandcastle',
          detail: 'A moat, a tower, a tiny flag.',
          blurb: 'A kid walking past says it is the best one yet. Mood +2.',
          icon: Icons.castle_rounded,
          minutes: 25,
          energyDelta: -4,
          happiness: 2,
        ),
      ],
    ),
    'beach_shore.png': const PropFeature(
      key: 'beach_shore.png',
      title: 'Shoreline',
      subtitle: 'Low tide · Beach',
      tagline: 'Waves folding over each other endlessly.',
      intro:
          'The wet sand shines where the tide has pulled back. Small '
          'waves keep arriving and erasing your footprints.',
      icon: Icons.waves_rounded,
      actions: [
        VenueAction(
          id: 'watch_waves',
          label: 'Watch the waves roll in',
          detail: 'Nothing to catch, nowhere to be.',
          blurb: 'The rhythm slows your breathing. Energy +5, Mood +2.',
          icon: Icons.visibility_rounded,
          minutes: 20,
          energyDelta: 5,
          happiness: 2,
        ),
        VenueAction(
          id: 'collect_shells',
          label: 'Collect seashells',
          detail: 'One perfect spiral, three ordinary ones.',
          blurb: 'You line them up on a rock to dry. Mood +2.',
          icon: Icons.emoji_nature_rounded,
          minutes: 20,
          energyDelta: -3,
          happiness: 2,
        ),
        VenueAction(
          id: 'walk_waterline',
          label: 'Walk along the waterline',
          detail: 'Cool foam over your ankles.',
          blurb:
              'You walk until the beach curves out of sight. '
              'Strength +1, Health +1.',
          icon: Icons.directions_walk_rounded,
          minutes: 25,
          energyDelta: -5,
          strength: 1,
          health: 1,
        ),
      ],
    ),
    'fishing_tackle.png': const PropFeature(
      key: 'fishing_tackle.png',
      title: 'Tackle Box',
      subtitle: 'Old pier · Fishing Area',
      tagline: 'Hooks, floats, and a tangle of line.',
      intro:
          'An open tackle box sits on the pier planks. Bright lures '
          'gleam in their little compartments.',
      icon: Icons.inventory_2_rounded,
      actions: [
        VenueAction(
          id: 'sort_tackle',
          label: 'Sort the hooks and floats',
          detail: 'Small things, tidy compartments.',
          blurb: 'You straighten the whole box. Intelligence +1.',
          icon: Icons.category_rounded,
          minutes: 15,
          energyDelta: -3,
          intelligence: 1,
        ),
        VenueAction(
          id: 'learn_knot',
          label: 'Learn to tie a fishing knot',
          detail: 'Loop, twist, pull.',
          blurb:
              'The knot holds tight when you test it. '
              'Intelligence +1, Strength +1.',
          icon: Icons.gesture_rounded,
          minutes: 15,
          energyDelta: -2,
          intelligence: 1,
          strength: 1,
        ),
        VenueAction(
          id: 'buy_bait',
          label: 'Buy a box of bait',
          detail: 'The smell is part of the experience.',
          blurb:
              'You leave the box by the pier. The fish are thinking it '
              'over. Mood +1.',
          icon: Icons.shopping_bag_rounded,
          moneyCost: 15,
          minutes: 5,
          happiness: 1,
          setFlag: 'bought_bait',
        ),
      ],
    ),
    'fishing_water.png': const PropFeature(
      key: 'fishing_water.png',
      title: 'Fishing Water',
      subtitle: 'Old pier · Fishing Area',
      tagline: 'Something large just surfaced.',
      intro:
          'The water is dark and calm under the pier. A float bobs twenty '
          'meters out, and silver shapes move below.',
      icon: Icons.phishing_rounded,
      actions: [
        VenueAction(
          id: 'watch_water',
          label: 'Watch the water',
          detail: 'Nothing to catch, nowhere to be.',
          blurb: 'The ripples rearrange themselves. Energy +5, Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 15,
          energyDelta: 5,
          happiness: 1,
        ),
        VenueAction(
          id: 'skip_stones',
          label: 'Skip stones off the pier',
          detail: 'Aim for the calm patch.',
          blurb: 'Six bounces and a clean plop. Mood +2.',
          icon: Icons.circle_rounded,
          minutes: 10,
          energyDelta: -2,
          happiness: 2,
        ),
        VenueAction(
          id: 'spot_fish',
          label: 'Spot the big fish',
          detail: 'Patience, then a shadow moving.',
          blurb: 'A long dark shape turns under the pier. Intelligence +1.',
          icon: Icons.search_rounded,
          minutes: 15,
          energyDelta: -2,
          intelligence: 1,
          happiness: 1,
        ),
      ],
    ),
    'hotel_lounge.png': const PropFeature(
      key: 'hotel_lounge.png',
      title: 'Lobby Lounge',
      subtitle: 'Grand lobby · Hotel',
      tagline: 'Deep armchairs and quiet jazz.',
      intro:
          'Deep armchairs sit around a low table. The piano drifts in '
          'from the lobby, slow and warm.',
      icon: Icons.weekend_rounded,
      actions: [
        VenueAction(
          id: 'armchair_rest',
          label: 'Sink into an armchair',
          detail: 'Deep cushions, quiet jazz.',
          blurb:
              'You sink in and let the piano do the thinking. '
              'Energy +15, Mood +1.',
          icon: Icons.chair_rounded,
          minutes: 30,
          energyDelta: 15,
          happiness: 1,
        ),
        VenueAction(
          id: 'read_newspaper',
          label: 'Read the lobby newspaper',
          detail: 'Yesterday’s news is still news.',
          blurb:
              'You skim the headlines and the crossword. '
              'Intelligence +1, Mood +1.',
          icon: Icons.newspaper_rounded,
          minutes: 15,
          intelligence: 1,
          happiness: 1,
        ),
        VenueAction(
          id: 'listen_piano',
          label: 'Listen to the pianist',
          detail: 'Every song is slightly too slow.',
          blurb: 'You lean on the rail and let the last chord hang. Mood +2.',
          icon: Icons.piano_rounded,
          minutes: 20,
          happiness: 2,
        ),
      ],
    ),
    'hotel_elevator.png': const PropFeature(
      key: 'hotel_elevator.png',
      title: 'Elevator',
      subtitle: 'Grand lobby · Hotel',
      tagline: 'Floors 1 to 12 and a brass button panel.',
      intro:
          'The doors open with a soft chime. A mirror lines the back '
          'wall, and the button panel glows warm yellow.',
      icon: Icons.elevator_rounded,
      actions: [
        VenueAction(
          id: 'ride_rooftop',
          label: 'Ride up to the rooftop floor',
          detail: 'The whole town from twelve floors up.',
          blurb:
              'The doors open onto a skyline and a warm breeze. '
              'Mood +2, Charm +1.',
          icon: Icons.apartment_rounded,
          minutes: 10,
          happiness: 2,
          charm: 1,
        ),
        VenueAction(
          id: 'press_buttons',
          label: 'Press every floor button',
          detail: 'A terrible idea that is still fun.',
          blurb:
              'You stop on every floor and greet three guests. '
              'Mood +1.',
          icon: Icons.touch_app_rounded,
          minutes: 15,
          happiness: 1,
        ),
        VenueAction(
          id: 'hotel_directory',
          label: 'Check the hotel directory',
          detail: 'Restaurant, pool, ballroom, gym.',
          blurb: 'You learn where everything is. Intelligence +1.',
          icon: Icons.list_alt_rounded,
          minutes: 5,
          intelligence: 1,
        ),
      ],
    ),
    'town_plant.png': const PropFeature(
      key: 'town_plant.png',
      title: 'Potted Plant',
      subtitle: 'A quiet corner plant',
      tagline: 'A little green in the corner.',
      intro:
          'A leafy plant sits in a clay pot, a little dusty but very much '
          'alive. Someone has tucked a wooden tag into the soil.',
      icon: Icons.local_florist_rounded,
      actions: [
        VenueAction(
          id: 'plant_water',
          label: 'Water the plant',
          detail: 'A cup from the tap, slow and steady.',
          blurb: 'The dry soil drinks it up. The leaves look happier. Mood +1.',
          icon: Icons.water_drop_rounded,
          minutes: 5,
          energyDelta: -1,
          happiness: 1,
          oncePerDay: true,
          onceMessage: 'The plant has enough water for today.',
        ),
        VenueAction(
          id: 'plant_trim',
          label: 'Trim the dry leaves',
          detail: 'A pinch here and there.',
          blurb:
              'You pinch off the brown tips. The plant stands a little taller.',
          icon: Icons.content_cut_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        VenueAction(
          id: 'plant_admire',
          label: 'Admire the leaves',
          detail: 'Green, patient, and growing.',
          blurb: 'You look at the leaves and let your eyes rest. Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 2,
          happiness: 1,
        ),
      ],
    ),
    'town_water_cooler.png': const PropFeature(
      key: 'town_water_cooler.png',
      title: 'Water Cooler',
      subtitle: 'Down the hall',
      tagline: 'Cold water and a stack of paper cups.',
      intro:
          'The big blue bottle blurbles softly when you press the tap. '
          'A row of paper cups waits beside it.',
      icon: Icons.water_drop_rounded,
      actions: [
        VenueAction(
          id: 'cooler_cup',
          label: 'Fill a paper cup',
          detail: 'Cold water, one long sip.',
          blurb: 'The cold water wakes you right up. Energy +3, Health +1.',
          icon: Icons.local_drink_rounded,
          minutes: 5,
          energyDelta: 3,
          health: 1,
          oncePerDay: true,
          onceMessage: 'You have had enough water for now.',
        ),
        VenueAction(
          id: 'cooler_chat',
          label: 'Chat by the cooler',
          detail: 'A quick word with whoever passes by.',
          blurb: 'You trade a joke with a passer-by. Charm +1.',
          icon: Icons.forum_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        VenueAction(
          id: 'cooler_poster',
          label: 'Read the poster above it',
          detail: 'Wash hands, drink water, take breaks.',
          blurb: 'You pick up a healthy habit. Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 3,
          intelligence: 1,
        ),
      ],
    ),
    'town_vending.png': const PropFeature(
      key: 'town_vending.png',
      title: 'Vending Machine',
      subtitle: 'By the wall',
      tagline: 'Snacks behind a humming glass front.',
      intro:
          'The machine hums and glows. Rows of snacks hang behind the '
          'glass, each with its own little coil.',
      icon: Icons.local_drink_rounded,
      actions: [
        VenueAction(
          id: 'vending_snack',
          label: 'Buy a pack of biscuits',
          detail: 'Spiral A4, one gentle thunk.',
          blurb: 'Crisp, sweet, and gone too fast. Energy +5, Mood +1.',
          icon: Icons.cookie_rounded,
          moneyCost: 15,
          minutes: 10,
          energyDelta: 5,
          happiness: 1,
        ),
        VenueAction(
          id: 'vending_juice',
          label: 'Buy a cold juice',
          detail: 'The button light blinks green.',
          blurb: 'Cold and fruity. Energy +3.',
          icon: Icons.local_drink_rounded,
          moneyCost: 10,
          minutes: 5,
          energyDelta: 3,
        ),
        VenueAction(
          id: 'vending_browse',
          label: 'Window-shop the buttons',
          detail: 'So many snacks, so little change.',
          blurb: 'You study the rows and pick a favorite for next time.',
          icon: Icons.visibility_rounded,
          minutes: 2,
        ),
      ],
    ),
  };
}
