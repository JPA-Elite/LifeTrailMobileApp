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
  };
}
