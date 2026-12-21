import 'package:flutter/material.dart';

import '../../models/venue.dart';
import '../state/game_state.dart';
import 'venue_system.dart';

/// One small job on a town building's daily board (school notices, café
/// specials, the hospital schedule, the fishing catch board…).
class TownDailyTask {
  const TownDailyTask({
    required this.label,
    required this.detail,
    required this.blurb,
    required this.icon,
    required this.minutes,
    this.energyDelta = 0,
    this.moneyCost = 0,
    this.moneyGain = 0,
    this.happiness = 0,
    this.charm = 0,
    this.intelligence = 0,
    this.strength = 0,
    this.education = 0,
    this.health = 0,
  });

  final String label;
  final String detail;
  final String blurb;
  final IconData icon;
  final int minutes;
  final int energyDelta;
  final int moneyCost;
  final int moneyGain;
  final int happiness;
  final int charm;
  final int intelligence;
  final int strength;
  final int education;
  final int health;
}

/// The live daily spot of one town building: its own art key, title and a
/// pool of small errands that rotates from day to day.
class TownDailySpot {
  const TownDailySpot({
    required this.locationId,
    required this.key,
    required this.title,
    required this.tagline,
    required this.icon,
    required this.pool,
  });

  final String locationId;
  final String key;
  final String title;
  final String tagline;
  final IconData icon;
  final List<TownDailyTask> pool;
}

/// Stateful, day-aware feature scenes for every town building except the
/// repair shop and the book store (those keep their own richer systems).
class TownFeatures {
  const TownFeatures._();

  /// How many tasks are pinned to the board each day.
  static const int tasksPerDay = 3;

  static const List<TownDailySpot> spots = [
    TownDailySpot(
      locationId: 'school',
      key: 'school_notice_board.png',
      title: 'Class Notices',
      tagline: 'Homework, tryouts, and a lost-and-found note.',
      icon: Icons.push_pin_rounded,
      pool: [
        TownDailyTask(
          label: 'Copy the homework deadlines',
          detail: 'Three subjects, one neat list.',
          blurb: 'You write every deadline in your notebook. Education +1.',
          icon: Icons.edit_note_rounded,
          minutes: 10,
          energyDelta: -1,
          education: 1,
        ),
        TownDailyTask(
          label: 'Sign up for the study buddy list',
          detail: 'A name, a subject, a free period.',
          blurb: 'You add your name for algebra. A classmate smiles. Charm +1.',
          icon: Icons.forum_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Check the exam schedule',
          detail: 'Rooms and times for next week.',
          blurb: 'You find your room and breathe easier. Intelligence +1.',
          icon: Icons.assignment_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Tidy the notice board',
          detail: 'The corners are curling up.',
          blurb:
              'You pin the loose sheets straight. The teacher nods. Mood +1.',
          icon: Icons.push_pin_rounded,
          minutes: 15,
          energyDelta: -2,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'plaza',
      key: 'plaza_lost_found.png',
      title: 'Plaza Lost & Found',
      tagline: 'Umbrellas, wallets, and one lonely glove.',
      icon: Icons.inventory_2_rounded,
      pool: [
        TownDailyTask(
          label: 'Sort the lost umbrella basket',
          detail: 'Blue, red, and one tiny yellow one.',
          blurb: 'You pair the umbrellas with their tags. Charm +1.',
          icon: Icons.inventory_2_rounded,
          minutes: 15,
          energyDelta: -2,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Return a dropped ID card',
          detail: 'The owner waits near the fountain.',
          blurb: 'A grateful student waves from across the plaza. Charm +1.',
          icon: Icons.badge_rounded,
          minutes: 10,
          energyDelta: -2,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Log a found wallet',
          detail: 'Brown leather, two coins, a stamp card.',
          blurb: 'You write it in the ledger for the vendor. Mood +1.',
          icon: Icons.edit_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Help carry a box to the stall',
          detail: 'Tangerines are heavy.',
          blurb: 'The vendor tips you a coin and a tangerine. +₱15.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 20,
          energyDelta: -5,
          moneyGain: 15,
          strength: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'church',
      key: 'church_notice_board.png',
      title: 'Parish Bulletin',
      tagline: 'This week’s readings, choir, and a food drive.',
      icon: Icons.push_pin_rounded,
      pool: [
        TownDailyTask(
          label: 'Read today’s verse',
          detail: 'A quiet line from the old book.',
          blurb: 'The words stay with you. Mood +1, Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 10,
          happiness: 1,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Sign up for the food drive',
          detail: 'Saturday morning, brown paper bags.',
          blurb: 'You add your name to the list. Charm +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Light a candle for someone',
          detail: 'One small flame in the tray.',
          blurb: 'You think of home while the candle burns. Mood +2.',
          icon: Icons.local_fire_department_rounded,
          minutes: 5,
          happiness: 2,
        ),
        TownDailyTask(
          label: 'Stack the hymn books',
          detail: 'The choir room shelf is a mess.',
          blurb:
              'You stack them by size. The choir leader thanks you. Mood +1.',
          icon: Icons.menu_book_rounded,
          minutes: 20,
          energyDelta: -4,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'park',
      key: 'park_notice_board.png',
      title: 'Park Events Board',
      tagline: 'Clean-up day, morning stretch, and a lost dog flyer.',
      icon: Icons.push_pin_rounded,
      pool: [
        TownDailyTask(
          label: 'Join the morning stretch circle',
          detail: 'Toes, shoulders, deep breath.',
          blurb: 'You stretch with the regulars. Energy +2, Mood +1.',
          icon: Icons.self_improvement_rounded,
          minutes: 15,
          energyDelta: 2,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Read the tree guide',
          detail: 'Names of the old trees along the path.',
          blurb: 'You learn three tree names. Intelligence +1.',
          icon: Icons.park_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Help with the park clean-up',
          detail: 'Gloves and a bin bag from the shed.',
          blurb: 'You fill half a bag of litter. Charm +1, +₱10.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 25,
          energyDelta: -5,
          moneyGain: 10,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Check the lost dog flyer',
          detail: 'A brown puppy named Biscuit.',
          blurb: 'You note the number just in case. Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 5,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'workplace',
      key: 'cafe_special_board.png',
      title: 'Today’s Specials',
      tagline: 'Chalk notes from the morning shift.',
      icon: Icons.local_cafe_rounded,
      pool: [
        TownDailyTask(
          label: 'Write today’s specials on the board',
          detail: 'Neat letters, one long chalk.',
          blurb: 'The chalk squeaks while you write the list. +₱20, Charm +1.',
          icon: Icons.edit_rounded,
          minutes: 25,
          energyDelta: -3,
          moneyGain: 20,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Taste the new seasonal brew',
          detail: 'Small cup, a lot of foam.',
          blurb: 'Warm and sweet. Energy +3, Mood +2.',
          icon: Icons.coffee_rounded,
          minutes: 15,
          energyDelta: -2,
          moneyCost: 20,
          happiness: 2,
        ),
        TownDailyTask(
          label: 'Recommend a drink to a regular',
          detail: 'She cannot decide again.',
          blurb: 'She takes your pick and loves it. Charm +1.',
          icon: Icons.forum_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Wipe down the window table',
          detail: 'Crumbs and a coffee ring.',
          blurb: 'The table shines in the afternoon light. Mood +1.',
          icon: Icons.wash_rounded,
          minutes: 15,
          energyDelta: -3,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'bank',
      key: 'bank_rates_board.png',
      title: 'Bank Notice Board',
      tagline: 'Rates, fees, and a penny-saver challenge.',
      icon: Icons.savings_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the savings rates',
          detail: 'Small print, big numbers.',
          blurb: 'You compare the tiers and take notes. Intelligence +1.',
          icon: Icons.menu_book_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Roll your spare coins',
          detail: 'A jar of ₱1 and ₱5 coins.',
          blurb: 'You sort them into neat stacks. +₱15.',
          icon: Icons.savings_rounded,
          minutes: 20,
          energyDelta: -2,
          moneyGain: 15,
        ),
        TownDailyTask(
          label: 'Ask about a study fund',
          detail: 'For books and school fees.',
          blurb: 'The teller explains the steps kindly. Education +1.',
          icon: Icons.school_rounded,
          minutes: 15,
          education: 1,
        ),
        TownDailyTask(
          label: 'Read the safety poster',
          detail: 'Never share your PIN.',
          blurb: 'You tuck the tip in your memory. Intelligence +1, Charm +1.',
          icon: Icons.shield_rounded,
          minutes: 5,
          intelligence: 1,
          charm: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'mall',
      key: 'mall_promo_board.png',
      title: 'Mall Promo Board',
      tagline: 'Today’s discounts and the weekend raffle.',
      icon: Icons.shopping_bag_rounded,
      pool: [
        TownDailyTask(
          label: 'Enter the weekend raffle',
          detail: 'One free ticket, one hopeful wish.',
          blurb: 'You drop the ticket in the box. Mood +1.',
          icon: Icons.sell_rounded,
          minutes: 5,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Check today’s promo',
          detail: 'Buy one, get one on small snacks.',
          blurb: 'You note which stalls join in. Intelligence +1.',
          icon: Icons.receipt_long_rounded,
          minutes: 5,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Collect a free sample',
          detail: 'A tiny cup of mango juice.',
          blurb: 'Sweet and cold. Energy +2, Mood +1.',
          icon: Icons.local_drink_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Map the new stores',
          detail: 'The directory changed again.',
          blurb: 'You find the shortcut to the food court. Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'supermarket',
      key: 'supermarket_deals_board.png',
      title: 'Daily Deals Board',
      tagline: 'Today’s markdowns and a recipe card.',
      icon: Icons.shopping_basket_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the recipe card',
          detail: 'Tomato soup for a rainy day.',
          blurb: 'You remember the steps for home. Education +1.',
          icon: Icons.menu_book_rounded,
          minutes: 10,
          education: 1,
        ),
        TownDailyTask(
          label: 'Compare unit prices',
          detail: 'Big bag or small bag?',
          blurb: 'You do the math and pick the better deal. Intelligence +1.',
          icon: Icons.savings_rounded,
          minutes: 15,
          energyDelta: -1,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Restock the sample tray',
          detail: 'Tiny cubes of cheese.',
          blurb: 'You set out fresh picks and people smile. Charm +1, +₱15.',
          icon: Icons.inventory_2_rounded,
          minutes: 25,
          energyDelta: -4,
          moneyGain: 15,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Help a shopper reach a shelf',
          detail: 'The top shelf, of course.',
          blurb: 'You hand down the cereal box. Charm +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 5,
          energyDelta: -1,
          charm: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'pizzahut',
      key: 'pizzahut_special_board.png',
      title: 'Today’s Pizza Special',
      tagline: 'One new slice, one kind price.',
      icon: Icons.local_pizza_rounded,
      pool: [
        TownDailyTask(
          label: 'Taste the special slice',
          detail: 'Pepperoni and extra cheese.',
          blurb: 'Hot, stretchy cheese. Energy +4, Mood +2.',
          icon: Icons.local_pizza_rounded,
          minutes: 20,
          energyDelta: -2,
          moneyCost: 35,
          happiness: 2,
        ),
        TownDailyTask(
          label: 'Fold a stack of boxes',
          detail: 'The rush is about to start.',
          blurb: 'You fold twenty boxes in neat rows. +₱20.',
          icon: Icons.inventory_2_rounded,
          minutes: 25,
          energyDelta: -4,
          moneyGain: 20,
        ),
        TownDailyTask(
          label: 'Suggest a new topping',
          detail: 'Sweet corn and basil?',
          blurb: 'The cook raises an eyebrow, then nods. Charm +1.',
          icon: Icons.forum_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Wipe a booth table',
          detail: 'A family just left.',
          blurb: 'You wipe it clean for the next guests. Mood +1.',
          icon: Icons.restaurant_rounded,
          minutes: 15,
          energyDelta: -2,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'hospital',
      key: 'hospital_schedule_board.png',
      title: 'Clinic Schedule Board',
      tagline: 'Doctors on duty and health reminders.',
      icon: Icons.local_hospital_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the health tips',
          detail: 'Water, sleep, and washed hands.',
          blurb: 'You note one tip to keep. Health +1.',
          icon: Icons.medical_services_rounded,
          minutes: 10,
          health: 1,
        ),
        TownDailyTask(
          label: 'Do a posture stretch',
          detail: 'Shoulders back, chin up.',
          blurb: 'The knot in your neck loosens. Energy +3.',
          icon: Icons.self_improvement_rounded,
          minutes: 10,
          energyDelta: 3,
        ),
        TownDailyTask(
          label: 'Help at the waiting area',
          detail: 'Tidy the magazines and cups.',
          blurb: 'The nurse thanks you warmly. Charm +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 20,
          energyDelta: -3,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Check the pharmacy queue',
          detail: 'A short line today.',
          blurb: 'You read the counter signs while you wait. Intelligence +1.',
          icon: Icons.medication_rounded,
          minutes: 10,
          energyDelta: -1,
          intelligence: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'restaurant',
      key: 'restaurant_menu_board.png',
      title: 'Today’s Menu Board',
      tagline: 'Chef’s specials written in chalk.',
      icon: Icons.restaurant_rounded,
      pool: [
        TownDailyTask(
          label: 'Taste the chef’s special',
          detail: 'Garlic pasta with a little heat.',
          blurb: 'Rich and warm. Energy +4, Mood +2.',
          icon: Icons.dinner_dining_rounded,
          minutes: 25,
          energyDelta: -2,
          moneyCost: 45,
          happiness: 2,
        ),
        TownDailyTask(
          label: 'Polish a tray of glasses',
          detail: 'They need to sparkle.',
          blurb: 'You rub each glass until it shines. +₱20, Charm +1.',
          icon: Icons.wash_rounded,
          minutes: 25,
          energyDelta: -4,
          moneyGain: 20,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Ask about the soup of the day',
          detail: 'Pumpkin or something secret?',
          blurb: 'Chef Mario waves a wooden spoon. Mood +1.',
          icon: Icons.forum_rounded,
          minutes: 5,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Read the dessert list',
          detail: 'Cakes and a custard.',
          blurb: 'You pick a favorite for later. Intelligence +1.',
          icon: Icons.cake_rounded,
          minutes: 5,
          intelligence: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'laundry',
      key: 'laundry_lost_sock_board.png',
      title: 'Lost Sock Board',
      tagline: 'Lonely socks looking for their partner.',
      icon: Icons.local_laundry_service_rounded,
      pool: [
        TownDailyTask(
          label: 'Match two lonely socks',
          detail: 'Blue stripes and one plain.',
          blurb: 'You pin them together on the board. Mood +1.',
          icon: Icons.local_laundry_service_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Read the care tips',
          detail: 'Cold rinse, low spin.',
          blurb: 'You remember the setting for home. Education +1.',
          icon: Icons.menu_book_rounded,
          minutes: 10,
          education: 1,
        ),
        TownDailyTask(
          label: 'Wipe the folding table',
          detail: 'Lint and stray threads.',
          blurb: 'You sweep it clean in a minute. Mood +1.',
          icon: Icons.wash_rounded,
          minutes: 15,
          energyDelta: -2,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Help fold a basket of towels',
          detail: 'A neighbor is running late.',
          blurb: 'You fold them into soft squares. Charm +1, +₱10.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 20,
          energyDelta: -3,
          moneyGain: 10,
          charm: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'police',
      key: 'police_blotter.png',
      title: 'Daily Blotter & Lost Items',
      tagline: 'Notices, lost items, and a safety reminder.',
      icon: Icons.local_police_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the safety bulletin',
          detail: 'Simple things that prevent trouble.',
          blurb: 'You remember the lock-your-bike tip. Intelligence +1.',
          icon: Icons.shield_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Hand in a found item',
          detail: 'A small umbrella left on a bench.',
          blurb: 'The officer logs it and nods. Charm +1.',
          icon: Icons.inventory_2_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Check the lost-and-found shelf',
          detail: 'Caps, bottles, and a single earphone.',
          blurb: 'You straighten the shelf while you look. Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Read the lost pet poster',
          detail: 'A friendly gray cat named Mochi.',
          blurb: 'You note the number just in case. Mood +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 5,
          happiness: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'computer',
      key: 'computer_ticket_board.png',
      title: 'Service Ticket Board',
      tagline: 'Today’s repair queue and tech tips.',
      icon: Icons.computer_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the tech tips',
          detail: 'Backups and cable labels.',
          blurb: 'You note a tip for your own laptop. Intelligence +1.',
          icon: Icons.computer_rounded,
          minutes: 10,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Help diagnose a slow PC',
          detail: 'It is always the startup apps.',
          blurb: 'You find the culprit in minutes. Intelligence +1, Charm +1.',
          icon: Icons.build_rounded,
          minutes: 20,
          energyDelta: -3,
          intelligence: 1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Tidy the cable box',
          detail: 'Three chargers, one mighty knot.',
          blurb: 'You unknot them and label each. Mood +1.',
          icon: Icons.settings_rounded,
          minutes: 15,
          energyDelta: -2,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Test a repaired keyboard',
          detail: 'Every key, one by one.',
          blurb: 'All the keys click nicely. +₱15.',
          icon: Icons.build_circle_rounded,
          minutes: 20,
          energyDelta: -2,
          moneyGain: 15,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'amusement',
      key: 'amusement_prize_booth.png',
      title: 'Prize Booth',
      tagline: 'Stuffed animals and tiny plastic toys.',
      icon: Icons.attractions_rounded,
      pool: [
        TownDailyTask(
          label: 'Try the claw machine',
          detail: 'One coin, steady hands.',
          blurb: 'You almost win a plush! Energy +1, Mood +2.',
          icon: Icons.sports_esports_rounded,
          minutes: 15,
          energyDelta: -1,
          moneyCost: 20,
          happiness: 2,
        ),
        TownDailyTask(
          label: 'Pick a prize for a kid',
          detail: 'The small ones cost only a ticket.',
          blurb: 'The kid hugs the plush and grins. Charm +1.',
          icon: Icons.icecream_rounded,
          minutes: 10,
          energyDelta: -1,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Read the ride height chart',
          detail: 'Just to see if you are tall enough.',
          blurb: 'You check all your favorite rides. Mood +1.',
          icon: Icons.assignment_rounded,
          minutes: 5,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Help the booth clerk',
          detail: 'Refill the prize bags.',
          blurb: 'The clerk hands you a thank-you ticket. +₱15.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 20,
          energyDelta: -3,
          moneyGain: 15,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'beach',
      key: 'beach_surf_board.png',
      title: 'Surf & Tide Board',
      tagline: 'Today’s waves, tide, and shell swaps.',
      icon: Icons.beach_access_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the tide chart',
          detail: 'High tide at four.',
          blurb: 'You plan your walk along the shoreline. Intelligence +1.',
          icon: Icons.waves_rounded,
          minutes: 5,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Collect shells for the swap box',
          detail: 'Only the empty ones.',
          blurb: 'You find a pink scallop and a spiral. Mood +2.',
          icon: Icons.emoji_nature_rounded,
          minutes: 20,
          energyDelta: -2,
          happiness: 2,
        ),
        TownDailyTask(
          label: 'Join the beach clean-up',
          detail: 'Gloves from the lifeguard tower.',
          blurb: 'You fill a bag of stray wrappers. Charm +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 25,
          energyDelta: -4,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Do beach stretches',
          detail: 'Breathe with the waves.',
          blurb: 'Your shoulders relax in the sea air. Energy +3.',
          icon: Icons.self_improvement_rounded,
          minutes: 15,
          energyDelta: 3,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'fishing',
      key: 'fishing_catch_board.png',
      title: 'Daily Catch Board',
      tagline: 'What is biting, and the daily limits.',
      icon: Icons.waves_rounded,
      pool: [
        TownDailyTask(
          label: 'Read the catch limits',
          detail: 'Size rules for every fish.',
          blurb: 'You learn what to keep and what to release. Education +1.',
          icon: Icons.assignment_rounded,
          minutes: 10,
          education: 1,
        ),
        TownDailyTask(
          label: 'Help untangle a net',
          detail: 'A long job under the sun.',
          blurb: 'Your fingers hurt, but the net is neat. Charm +1.',
          icon: Icons.volunteer_activism_rounded,
          minutes: 25,
          energyDelta: -4,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Weigh a fish for a fisherman',
          detail: 'It looks bigger than it is.',
          blurb: 'The scale says 2.4 kilos. He beams at you. Mood +1.',
          icon: Icons.waves_rounded,
          minutes: 15,
          energyDelta: -2,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Check the bait fridge',
          detail: 'Ice, seaweed, and little silver fish.',
          blurb: 'You wipe the shelf and read the labels. Intelligence +1.',
          icon: Icons.kitchen_rounded,
          minutes: 10,
          energyDelta: -1,
          intelligence: 1,
        ),
      ],
    ),
    TownDailySpot(
      locationId: 'hotel',
      key: 'hotel_concierge_board.png',
      title: 'Concierge Board',
      tagline: 'Local tips and the guest book of the day.',
      icon: Icons.hotel_rounded,
      pool: [
        TownDailyTask(
          label: 'Ask for a local map',
          detail: 'The best spots, marked in pen.',
          blurb: 'The concierge circles a quiet café. Mood +1.',
          icon: Icons.visibility_rounded,
          minutes: 10,
          energyDelta: -1,
          happiness: 1,
        ),
        TownDailyTask(
          label: 'Write a line in the guest book',
          detail: 'Something kind for the next guest.',
          blurb: 'You write: “The lounge chairs are the softest.” Charm +1.',
          icon: Icons.edit_rounded,
          minutes: 10,
          charm: 1,
        ),
        TownDailyTask(
          label: 'Check the event calendar',
          detail: 'A piano night and a walking tour.',
          blurb: 'You read the schedule for the week. Intelligence +1.',
          icon: Icons.assignment_rounded,
          minutes: 5,
          intelligence: 1,
        ),
        TownDailyTask(
          label: 'Tidy the brochure rack',
          detail: 'Maps and museum flyers.',
          blurb: 'You stack the brochures neatly. Mood +1.',
          icon: Icons.inventory_2_rounded,
          minutes: 15,
          energyDelta: -2,
          happiness: 1,
        ),
      ],
    ),
  ];

  /// The task rotation shown on [day] for [spot].
  static List<(int, TownDailyTask)> tasksForDay(TownDailySpot spot, int day) {
    final n = spot.pool.length;
    final start = (day - 1) % n;
    return [
      for (var i = 0; i < tasksPerDay; i++)
        ((start + i) % n, spot.pool[(start + i) % n]),
    ];
  }

  static TownDailySpot? spotFor(String locationId, String featureKey) {
    for (final spot in spots) {
      if (spot.locationId == locationId && spot.key == featureKey) {
        return spot;
      }
    }
    for (final spot in spots) {
      if (spot.key == featureKey) return spot;
    }
    return null;
  }

  /// Builds the live venue for [featureKey], or null when this is not one of
  /// the town daily boards.
  static Venue? venueFor(GameState gs, String locationId, String featureKey) {
    final spot = spotFor(locationId, featureKey);
    if (spot == null) return null;
    final base = VenueCatalog.forId(spot.locationId);
    if (base == null) return null;
    final tasks = tasksForDay(spot, gs.time.day);
    final done = [
      for (final (index, _) in tasks)
        if (gs.flags[venueDailyFlagKey(spot.locationId, 'daily_$index')] ==
            gs.time.day)
          1,
    ].length;
    final allDone = done >= tasks.length;
    final intro = allDone
        ? 'Every note on the ${spot.title} is done for today. New ones appear '
              'tomorrow morning.'
        : 'The ${spot.title} for Day ${gs.time.day} lists ${tasks.length} '
              'small things to do. You have finished $done of them.';
    return Venue(
      id: base.id,
      title: spot.title,
      subtitle: '${base.subtitle} · Daily',
      tagline: spot.tagline,
      intro: intro,
      icon: spot.icon,
      scene: base.scene,
      background: base.background,
      panel: base.panel,
      accent: base.accent,
      glow: base.glow,
      ink: base.ink,
      muted: base.muted,
      accentInk: base.accentInk,
      actions: [
        for (final (index, task) in tasks)
          VenueAction(
            id: 'daily_$index',
            label: task.label,
            detail: task.detail,
            blurb: task.blurb,
            icon: task.icon,
            minutes: task.minutes,
            energyDelta: task.energyDelta,
            moneyCost: task.moneyCost,
            moneyGain: task.moneyGain,
            happiness: task.happiness,
            charm: task.charm,
            intelligence: task.intelligence,
            strength: task.strength,
            education: task.education,
            health: task.health,
            oncePerDay: true,
            onceMessage: 'You already did that today. Come back tomorrow.',
            incrementFlag: '${spot.locationId}_errands_total',
          ),
      ],
    );
  }
}

/// Convenience alias so game code can ask for stateful town scenes without
/// importing the catalog.
Venue? townFeatureVenue(GameState gs, String locationId, String featureKey) =>
    TownFeatures.venueFor(gs, locationId, featureKey);

/// Art keys handled by [TownFeatures] (kept in sync with
/// `PropFeatureCatalog.statefulKeys`).
const Set<String> townStatefulKeys = {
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
