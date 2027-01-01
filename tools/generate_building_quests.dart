// Generates the per-building quest pools and the special mission pools:
//   assets/data/quests/buildings/<building>.json
//   assets/data/quests/rides.json
//   assets/data/quests/world.json
// Each pool gets exactly 1000 unique quests:
//   easy   -> small job, low money
//   medium -> balanced job, medium money
//   hard   -> big job, big money (unlocks after 2 completed quests)
//
// Run from the project root:
//   dart run tools/generate_building_quests.dart
//
// Every objective points at a real game event that the game records when the
// player does that activity:
//   venue.<building>.<actionId>  for building actions
//   venue.<building>.daily       for the building's daily board task
//   venue.<building>.event/job/chalk/challenge for feature boards
//   activity.<activityId>        for home activities
//
// When you add a new building feature, add its action below and run the tool
// again so the building still has 1000 quests.

import 'dart:convert';
import 'dart:io';

class Act {
  const Act(this.event, this.label, this.short);
  final String event;
  final String label; // full objective text
  final String short; // short name used in quest titles
}

class BuildingDef {
  const BuildingDef(this.id, this.name, this.actions);
  final String id;
  final String name;
  final List<Act> actions;
}

const int questsPerBuilding = 1000;
const Map<String, String> tierWord = {
  'easy': 'Easy',
  'medium': 'Medium',
  'hard': 'Hard',
};

const Map<String, List<String>> prefixes = {
  'easy': [
    'Quick',
    'Small',
    'Easy',
    'Simple',
    'Light',
    'Short',
    'Tiny',
    'Calm',
    'Neat',
    'Fresh',
  ],
  'medium': ['Steady', 'Busy', 'Balanced', 'Daily', 'Fair', 'Handy'],
  'hard': ['Big', 'Grand', 'Master', 'Epic', 'Bold', 'Heavy', 'Prime'],
};

const Map<String, List<int>> singleCounts = {
  'easy': [1, 2],
  'medium': [1, 2, 3],
  'hard': [1, 2, 3, 4, 5],
};

const Map<String, List<int>> doubleCounts = {
  'easy': [1],
  'medium': [1, 2],
  'hard': [1, 2, 3],
};

/// Share of a building's 1000 quests for each difficulty.
const int easyTarget = 250;
const int mediumTarget = 550; // easy + medium together

List<BuildingDef> _buildings() {
  List<Act> V(String building, List<List<String>> rows) => [
    for (final r in rows) Act('venue.$building.${r[0]}', r[1], r[2]),
  ];

  return [
    BuildingDef('home', 'Home', [
      const Act('activity.eat', 'Eat a meal at home', 'Eat a Meal'),
      const Act(
        'activity.cook_breakfast',
        'Cook breakfast at home',
        'Cook Breakfast',
      ),
      const Act('activity.cook_lunch', 'Cook lunch at home', 'Cook Lunch'),
      const Act('activity.cook_dinner', 'Cook dinner at home', 'Cook Dinner'),
      const Act(
        'activity.eat_cooked',
        'Eat a meal at the dining table',
        'Dine at the Table',
      ),
      const Act(
        'activity.tv_movie',
        'Watch a movie on TV at home',
        'Watch a Movie',
      ),
      const Act('activity.tv_news', 'Watch the news on TV', 'Watch the News'),
      const Act(
        'activity.tv_cartoon',
        'Watch cartoons on TV',
        'Watch Cartoons',
      ),
      const Act(
        'activity.tv_internet',
        'Browse the internet on TV',
        'Browse TV Internet',
      ),
      const Act('activity.study', 'Study at home', 'Study at Home'),
      const Act('activity.rest', 'Rest at home', 'Take a Home Rest'),
      const Act(
        'activity.socialize',
        'Talk with your family',
        'Talk with Family',
      ),
      const Act('activity.sleep', 'Sleep until morning', 'Sleep Well'),
      const Act(
        'activity.telescope',
        'Look through the telescope',
        'Use the Telescope',
      ),
      const Act('activity.wardrobe', 'Change your outfit', 'Change Outfit'),
    ]),
    BuildingDef('school', 'School', [
      ...V('school', [
        ['attend_class', 'Attend a class at School', 'Attend Class'],
        [
          'study_window',
          'Study by the window at School',
          'Study by the Window',
        ],
        ['ask_teacher', 'Ask the teacher for help', 'Ask the Teacher'],
        ['lend_pen', 'Lend a classmate a pen', 'Lend a Pen'],
      ]),
      const Act(
        'venue.school.daily',
        'Finish a task on the School notice board',
        'School Notice Board',
      ),
      const Act('activity.quiz', 'Take a school quiz', 'Take a School Quiz'),
    ]),
    BuildingDef('plaza', 'Plaza', [
      ...V('plaza', [
        ['make_wish', 'Toss a coin in the Plaza fountain', 'Make a Wish'],
        ['find_wallet', 'Search the Plaza benches', 'Search the Benches'],
        [
          'vendor_stories',
          'Trade stories with the Plaza vendors',
          'Vendor Stories',
        ],
        ['buy_bread', 'Buy warm bread at the Plaza stall', 'Buy Warm Bread'],
      ]),
      const Act(
        'venue.plaza.daily',
        'Finish a task at the Plaza lost and found',
        'Plaza Lost & Found',
      ),
    ]),
    BuildingDef('church', 'Church', [
      ...V('church', [
        ['light_candle', 'Light a candle at Church', 'Light a Candle'],
        ['attend_service', 'Attend a Church service', 'Attend Service'],
        ['volunteer', 'Help set up at Church', 'Help at Church'],
        ['quiet_pew', 'Sit quietly in a Church pew', 'Quiet Pew Sit'],
      ]),
      const Act(
        'venue.church.daily',
        'Finish a task on the Church notice board',
        'Church Notice Board',
      ),
    ]),
    BuildingDef('park', 'Park', [
      ...V('park', [
        ['gym_session', 'Train at the Park outdoor gym', 'Outdoor Gym'],
        ['jog', 'Jog the Park riverside loop', 'Riverside Jog'],
        ['meditate', 'Meditate under the Park tree', 'Meditate'],
        ['feed_ducks', 'Feed the ducks at Park', 'Feed the Ducks'],
      ]),
      const Act(
        'venue.park.daily',
        'Finish a task on the Park notice board',
        'Park Notice Board',
      ),
    ]),
    BuildingDef('workplace', 'Sunbeam Café', [
      ...V('workplace', [
        [
          'order_flat_white',
          'Order a flat white at Sunbeam Café',
          'Flat White',
        ],
        ['cafe_shift', 'Work the evening shift at Sunbeam Café', 'Café Shift'],
        [
          'bake_batch',
          'Help bake the morning batch at Sunbeam Café',
          'Bake a Batch',
        ],
        ['window_seat', 'Take the window seat at Sunbeam Café', 'Window Seat'],
      ]),
      const Act(
        'venue.workplace.daily',
        'Finish a task on the Café special board',
        'Café Special Board',
      ),
    ]),
    BuildingDef('bank', 'First Bank', [
      ...V('bank', [
        [
          'withdraw_allowance',
          'Withdraw your allowance at First Bank',
          'Collect Allowance',
        ],
        ['check_balance', 'Ask the teller for your balance', 'Check Balance'],
        [
          'open_savings',
          'Open a savings account at First Bank',
          'Open Savings',
        ],
        ['marble_wait', 'Wait under the fan at First Bank', 'Marble Hall Wait'],
      ]),
      const Act(
        'venue.bank.daily',
        'Finish a task on the Bank rates board',
        'Bank Rates Board',
      ),
    ]),
    BuildingDef('mall', 'Grand Mall', [
      ...V('mall', [
        ['buy_snacks', 'Buy snacks at Grand Mall', 'Buy Snacks'],
        ['window_shop', 'Window-shop at Grand Mall', 'Window Shop'],
        ['food_court', 'Eat at the Grand Mall food court', 'Food Court Meal'],
        ['arcade', 'Play at the Grand Mall arcade', 'Arcade Round'],
      ]),
      const Act(
        'venue.mall.daily',
        'Finish a task on the Mall promo board',
        'Mall Promo Board',
      ),
    ]),
    BuildingDef('repair', 'Fix-It Repair', [
      ...V('repair', [
        [
          'repair_bike',
          'Repair your bike at Fix-It Repair',
          'Repair Your Bike',
        ],
        ['help_repairs', 'Help around Fix-It Repair', 'Help at the Shop'],
        [
          'browse_parts',
          'Browse the parts wall at Fix-It Repair',
          'Browse Parts',
        ],
        ['radio_wait', 'Wait while the mechanic works', 'Wait by the Radio'],
      ]),
      const Act(
        'venue.repair.job',
        'Finish a repair job order',
        'Finish a Repair Job',
      ),
      const Act(
        'venue.repair.chalk',
        'Draw on the repair chalkboard',
        'Chalkboard Draw',
      ),
    ]),
    BuildingDef('bookstore', 'Book Store', [
      ...V('bookstore', [
        ['read_manga', 'Read a manga volume at the Book Store', 'Read a Manga'],
        ['study_guide', 'Study a guide at the Book Store', 'Study Guide'],
        ['buy_notebook', 'Buy a notebook at the Book Store', 'Buy a Notebook'],
        [
          'sell_reviewers',
          'Sell old reviewers at the Book Store',
          'Sell Reviewers',
        ],
      ]),
      const Act(
        'venue.bookstore.event',
        'Join a Book Store event',
        'Join a Store Event',
      ),
      const Act(
        'venue.bookstore.challenge',
        'Join the Book Store reading challenge',
        'Reading Challenge',
      ),
    ]),
    BuildingDef('supermarket', 'Super Market', [
      ...V('supermarket', [
        ['buy_groceries', 'Buy groceries at Super Market', 'Buy Groceries'],
        [
          'stock_pantry',
          'Stock your pantry at Super Market',
          'Stock the Pantry',
        ],
        ['free_sample', 'Try the sample tray at Super Market', 'Try a Sample'],
        [
          'browse_aisles',
          'Browse the aisles at Super Market',
          'Browse the Aisles',
        ],
      ]),
      const Act(
        'venue.supermarket.daily',
        'Finish a task on the Super Market deals board',
        'Deals Board',
      ),
    ]),
    BuildingDef('pizzahut', 'Pizza Hut', [
      ...V('pizzahut', [
        ['eat_pizza', 'Order a pizza at Pizza Hut', 'Order a Pizza'],
        [
          'garlic_knots',
          'Share garlic knots at Pizza Hut',
          'Share Garlic Knots',
        ],
        [
          'dish_shift',
          'Take a dishwashing shift at Pizza Hut',
          'Dishwashing Shift',
        ],
        [
          'booth_rest',
          'Rest in the Pizza Hut corner booth',
          'Corner Booth Rest',
        ],
      ]),
      const Act(
        'venue.pizzahut.daily',
        'Finish a task on the Pizza Hut special board',
        'Special Board',
      ),
    ]),
    BuildingDef('hospital', 'Hospital', [
      ...V('hospital', [
        ['checkup', 'Get a check-up at the Hospital', 'Get a Check-up'],
        [
          'buy_vitamins',
          'Buy vitamins at the Hospital pharmacy',
          'Buy Vitamins',
        ],
        [
          'hospital_volunteer',
          'Volunteer at the Hospital',
          'Hospital Volunteer',
        ],
        [
          'waiting_chair',
          'Rest in the Hospital waiting room',
          'Waiting Room Rest',
        ],
      ]),
      const Act(
        'venue.hospital.daily',
        'Finish a task on the Hospital schedule board',
        'Schedule Board',
      ),
    ]),
    BuildingDef('restaurant', 'Restaurant', [
      ...V('restaurant', [
        ['dinner', 'Order dinner at the Restaurant', 'Order Dinner'],
        ['dessert', 'Order dessert at the Restaurant', 'Order Dessert'],
        ['compliment_chef', 'Compliment the chef', 'Compliment the Chef'],
        [
          'ask_job',
          'Ask about weekend work at the Restaurant',
          'Ask About Work',
        ],
      ]),
      const Act(
        'venue.restaurant.daily',
        'Finish a task on the Restaurant menu board',
        'Menu Board',
      ),
    ]),
    BuildingDef('laundry', 'Laundry Shop', [
      ...V('laundry', [
        [
          'wash_clothes',
          'Wash your clothes at the Laundry Shop',
          'Wash Clothes',
        ],
        [
          'fold_for_tips',
          'Help fold for tips at the Laundry Shop',
          'Fold for Tips',
        ],
        ['warm_up', 'Warm up by the dryers', 'Warm Up by the Dryers'],
        ['lost_sock', 'Check the lost-sock board', 'Lost Sock Board'],
      ]),
      const Act(
        'venue.laundry.daily',
        'Finish a task on the Laundry lost-sock board',
        'Laundry Board',
      ),
    ]),
    BuildingDef('police', 'Police Station', [
      ...V('police', [
        ['file_report', 'File a report at the Police Station', 'File a Report'],
        [
          'notice_board',
          'Read the Police Station notice board',
          'Read the Notice Board',
        ],
        ['desk_coffee', 'Accept a cup of station coffee', 'Station Coffee'],
        ['ask_safety', 'Ask about neighborhood safety', 'Ask About Safety'],
      ]),
      const Act(
        'venue.police.daily',
        'Finish a task on the Police blotter',
        'Police Blotter',
      ),
    ]),
    BuildingDef('computer', 'Computer Center', [
      ...V('computer', [
        [
          'internet_hour',
          'Rent an internet hour at the Computer Center',
          'Internet Hour',
        ],
        [
          'print_homework',
          'Print homework at the Computer Center',
          'Print Homework',
        ],
        ['lan_game', 'Join a LAN match at the Computer Center', 'LAN Match'],
        ['fix_printer', 'Help untangle the printer', 'Fix the Printer'],
      ]),
      const Act(
        'venue.computer.daily',
        'Finish a task on the Computer Center ticket board',
        'Ticket Board',
      ),
    ]),
    BuildingDef('amusement', 'Amusement Park', [
      ...V('amusement', [
        ['roller_coaster', 'Ride the roller coaster', 'Ride the Coaster'],
        ['midway_game', 'Play a midway game', 'Midway Game'],
        [
          'cotton_candy',
          'Buy cotton candy at the Amusement Park',
          'Cotton Candy',
        ],
        ['photo_booth', 'Use the photo booth', 'Photo Booth'],
      ]),
      const Act(
        'venue.amusement.daily',
        'Finish a task at the Amusement prize booth',
        'Prize Booth',
      ),
    ]),
    BuildingDef('beach', 'Beach', [
      ...V('beach', [
        ['swim', 'Swim past the break at the Beach', 'Swim Out'],
        ['sunbathe', 'Sunbathe at the Beach', 'Sunbathe'],
        ['sandcastle', 'Build a sandcastle at the Beach', 'Build a Sandcastle'],
        ['coconut', 'Buy a cold coconut at the Beach', 'Buy a Coconut'],
      ]),
      const Act(
        'venue.beach.daily',
        'Finish a task on the Beach surf board',
        'Surf Board',
      ),
    ]),
    BuildingDef('fishing', 'Fishing Area', [
      ...V('fishing', [
        [
          'fish_hour',
          'Fish for an hour at the Fishing Area',
          'Fish for an Hour',
        ],
        [
          'cast_for_fun',
          'Cast and release at the Fishing Area',
          'Cast and Release',
        ],
        ['buy_bait', 'Buy bait at the Fishing Area', 'Buy Bait'],
        [
          'watch_water',
          'Watch the water at the Fishing Area',
          'Watch the Water',
        ],
      ]),
      const Act(
        'venue.fishing.daily',
        'Finish a task on the Fishing catch board',
        'Catch Board',
      ),
    ]),
    BuildingDef('hotel', 'Hotel', [
      ...V('hotel', [
        ['lobby_rest', 'Rest in a Hotel lobby armchair', 'Lobby Armchair'],
        ['room_service', 'Order room service at the Hotel', 'Room Service'],
        ['book_room', 'Book a Hotel room for the night', 'Book a Room'],
        ['lobby_jazz', 'Listen to the Hotel pianist', 'Lobby Pianist'],
      ]),
      const Act(
        'venue.hotel.daily',
        'Finish a task at the Hotel concierge desk',
        'Concierge Desk',
      ),
    ]),
  ];
}

/// Ride mission actions. The game records these events in LifeGame when the
/// player hails, rides or gets off a passenger vehicle.
const List<Act> rideActions = [
  Act('ride.finish', 'Take a bus or van ride', 'Bus or Van Ride'),
  Act('ride.bus', 'Take a bus ride', 'Bus Ride'),
  Act('ride.van', 'Take a shuttle van ride', 'Van Ride'),
  Act('ride.hail', 'Stop a bus or van with HAIL', 'Hail a Ride'),
  Act('ride.stop_early', 'Tap STOP to get off early', 'Early Stop'),
  Act('ride.fountain', 'Ride to the Billboards Fountain', 'Fountain Ride'),
];

/// Plain words that tell the player how to do each ride action.
const Map<String, String> rideHints = {
  'ride.finish':
      'Stand near a road. Tap HAIL when a bus or van is close, pick any stop, '
      'pay the fare and step out.',
  'ride.bus':
      'Stand near a road. Tap HAIL when a bus is close, pick any stop, '
      'pay the fare and step out.',
  'ride.van':
      'Stand near a road. Tap HAIL when a shuttle van is close, pick any stop, '
      'pay the fare and step out.',
  'ride.hail': 'Stand near a road and tap HAIL when a bus or van is close.',
  'ride.stop_early':
      'While you are riding, tap STOP, wait for the vehicle to stop at the '
      'next safe spot and step out.',
  'ride.fountain':
      'Tap HAIL for a bus or van, pick Billboards Fountain as your stop and '
      'pay the fare.',
};

/// Town Life missions. The game records these events in LifeGame and
/// GameScreen when the player does the real action. They live in their own
/// pool file so the 21 building pools stay unchanged.
const List<Act> worldActions = [
  Act('flashlight.on', 'Flash the flashlight on', 'Flash the Flashlight'),
  Act('flashlight.5s', 'Use the flashlight for 5 seconds', 'Flashlight 5s'),
  Act('flashlight.15s', 'Use the flashlight for 15 seconds', 'Flashlight 15s'),
  Act('flashlight.30s', 'Use the flashlight for 30 seconds', 'Flashlight 30s'),
  Act('flashlight.60s', 'Use the flashlight for 60 seconds', 'Flashlight 60s'),
  Act('umbrella.rain', 'Open the umbrella in the rain', 'Umbrella in Rain'),
  Act(
    'fountain.walk_10s',
    'Walk around the Billboard Fountain for 10 seconds',
    'Fountain Walk 10s',
  ),
  Act(
    'fountain.walk_20s',
    'Walk around the Billboard Fountain for 20 seconds',
    'Fountain Walk 20s',
  ),
  Act(
    'fountain.walk_30s',
    'Walk around the Billboard Fountain for 30 seconds',
    'Fountain Walk 30s',
  ),
  Act(
    'fountain.walk_60s',
    'Walk around the Billboard Fountain for 60 seconds',
    'Fountain Walk 60s',
  ),
  Act(
    'emergency.health',
    'Collapse at 0 health and ride the ambulance to the Hospital',
    'Ambulance to Hospital',
  ),
  Act(
    'emergency.energy',
    'Reach 0 energy and finish the helper scene',
    'Zero Energy Help',
  ),
  Act(
    'emergency.happiness',
    'Reach 0 happiness and finish the cheering scene',
    'Zero Mood Help',
  ),
  Act('crash.bicycle', 'Get hit by a bicycle', 'Bicycle Hit'),
  Act('crash.ebike', 'Get hit by an e-bike', 'E-bike Hit'),
  Act('crash.tractor', 'Get hit by a tractor', 'Tractor Hit'),
  Act('crash.bus', 'Get hit by a school bus', 'School Bus Hit'),
  Act('crash.public_bus', 'Get hit by a public bus', 'Public Bus Hit'),
  Act('crash.minibus', 'Get hit by a minibus', 'Minibus Hit'),
  Act('crash.truck', 'Get hit by a truck', 'Truck Hit'),
  Act('crash.ambulance', 'Get hit by an ambulance', 'Ambulance Hit'),
  Act('crash.fire_truck', 'Get hit by a fire truck', 'Fire Truck Hit'),
  Act('crash.van', 'Get hit by a shuttle van', 'Shuttle Van Hit'),
  Act('crash.car', 'Get hit by a car', 'Car Hit'),
  Act('crash.any', 'Get hit by any vehicle', 'Vehicle Hit'),
  Act('atm.open', 'Open the ATM and enter your PIN', 'Use the ATM'),
  Act(
    'atm.withdraw',
    'Withdraw cash from the ATM',
    'ATM Withdraw',
  ),
  Act('atm.deposit', 'Deposit cash into the ATM', 'ATM Deposit'),
  Act('atm.change_pin', 'Change your ATM PIN', 'Change ATM PIN'),
  Act(
    'atm.transaction',
    'Finish an ATM transaction',
    'ATM Transaction',
  ),
  Act('ride.hail', 'Hail a passenger vehicle with HAIL', 'Hail Vehicles'),
];

/// Plain words that tell the player how to do each Town Life action.
const Map<String, String> worldHints = {
  'flashlight.on':
      'Wait for night. Tap the flashlight button to turn it on.',
  'flashlight.5s':
      'At night, tap the flashlight button and keep it on for 5 seconds.',
  'flashlight.15s':
      'At night, tap the flashlight button and keep it on for 15 seconds.',
  'flashlight.30s':
      'At night, tap the flashlight button and keep it on for 30 seconds.',
  'flashlight.60s':
      'At night, tap the flashlight button and keep it on for 60 seconds.',
  'umbrella.rain':
      'When rain falls outside, tap USE UMBRELLA and stay in the rain with it '
      'open.',
  'fountain.walk_10s':
      'Go to the Billboard Fountain in the center of town and walk around the '
      'plaza for 10 seconds without stopping.',
  'fountain.walk_20s':
      'Go to the Billboard Fountain in the center of town and walk around the '
      'plaza for 20 seconds without stopping.',
  'fountain.walk_30s':
      'Go to the Billboard Fountain in the center of town and walk around the '
      'plaza for 30 seconds without stopping.',
  'fountain.walk_60s':
      'Go to the Billboard Fountain in the center of town and walk around the '
      'plaza for 60 seconds without stopping.',
  'emergency.health':
      'Let your health reach 0. Wait for the ambulance and stay in it until '
      'you reach the Hospital.',
  'emergency.energy':
      'Let your energy reach 0. Stay still while a nearby person gives you food '
      'and water until the help scene ends.',
  'emergency.happiness':
      'Let your happiness reach 0. Stay still while a nearby person sits with '
      'you until the help scene ends.',
  'crash.bicycle':
      'Walk into the path of a moving bicycle. Each hit costs 1 health, so heal '
      'when you need to.',
  'crash.ebike':
      'Walk into the path of a moving e-bike. Each hit costs 1 health, so heal '
      'when you need to.',
  'crash.tractor':
      'Walk into the path of a moving tractor. Each hit costs 1 health, so heal '
      'when you need to.',
  'crash.bus':
      'Walk into the path of a moving school bus. Each hit costs 1 health, so '
      'heal when you need to.',
  'crash.public_bus':
      'Walk into the path of a moving public bus. Each hit costs 1 health, so '
      'heal when you need to.',
  'crash.minibus':
      'Walk into the path of a moving minibus. Each hit costs 1 health, so heal '
      'when you need to.',
  'crash.truck':
      'Walk into the path of a moving truck. Each hit costs 1 health, so heal '
      'when you need to.',
  'crash.ambulance':
      'Walk into the path of a moving ambulance. Each hit costs 1 health, so '
      'heal when you need to.',
  'crash.fire_truck':
      'Walk into the path of a moving fire truck. Each hit costs 1 health, so '
      'heal when you need to.',
  'crash.van':
      'Walk into the path of a moving shuttle van. Each hit costs 1 health, so '
      'heal when you need to.',
  'crash.car':
      'Walk into the path of a moving car. Each hit costs 1 health, so heal '
      'when you need to.',
  'crash.any':
      'Walk into the path of any moving vehicle. Each hit costs 1 health, so '
      'heal when you need to.',
  'atm.open':
      'Find an ATM in town or inside First Bank. Tap it and enter your PIN '
      '(default 000000).',
  'atm.withdraw':
      'Open an ATM, enter your PIN and withdraw cash from your bank balance.',
  'atm.deposit':
      'Open an ATM, enter your PIN and deposit some of your cash.',
  'atm.change_pin':
      'Open an ATM, enter your PIN and choose Change PIN.',
  'atm.transaction':
      'Open an ATM and finish a withdraw, deposit or PIN change.',
  'ride.hail': 'Stand near a road and tap HAIL when a bus or van is close.',
};

int _money(String tier, int totalCount, int index) {
  switch (tier) {
    case 'easy':
      return 20 + totalCount * 10 + (index % 3) * 5;
    case 'medium':
      return 70 + totalCount * 15 + (index % 4) * 10;
    default:
      return 200 + totalCount * 35 + (index % 5) * 20;
  }
}

List<Map<String, dynamic>> _generatePool(
  BuildingDef b,
  String Function(String tier, List<(Act, int)> steps, int money) describe, {
  bool spreadSingles = false,
}) {
  final quests = <Map<String, dynamic>>[];
  final titles = <String>{};

  String objId(int i) => 'o${i + 1}';
  var index = 0;

  void add(String tier, List<(Act, int)> steps, String prefix) {
    if (quests.length >= questsPerBuilding) return;
    final totalCount = steps.fold<int>(0, (sum, s) => sum + s.$2);
    final money = _money(tier, totalCount, index);
    final title = steps.length == 1
        ? '$prefix: ${steps[0].$1.short}${steps[0].$2 > 1 ? ' x${steps[0].$2}' : ''}'
        : '$prefix: ${steps[0].$1.short} x${steps[0].$2} + ${steps[1].$1.short} x${steps[1].$2}';
    index++;
    if (titles.contains(title)) {
      throw StateError('Duplicate title "$title" in ${b.id}');
    }
    titles.add(title);
    final desc = describe(tier, steps, money);
    final requires = tier == 'hard' ? 2 : 0;
    quests.add({
      'id': '${b.id}_${(quests.length + 1).toString().padLeft(4, '0')}',
      'tier': tier,
      'title': title,
      'description': desc,
      'objectives': [
        for (var i = 0; i < steps.length; i++)
          {
            'id': objId(i),
            'event': steps[i].$1.event,
            'text': steps[i].$1.label,
            if (steps[i].$2 != 1) 'count': steps[i].$2,
          },
      ],
      'money': money,
      if (requires != 0) 'requiresCompleted': requires,
    });
  }

  void addSingles(String tier, int limit) {
    if (spreadSingles) {
      // Give every action a share of the tier before moving on, so a pool
      // with many actions never leaves the later ones out.
      for (final count in singleCounts[tier]!) {
        for (final prefix in prefixes[tier]!) {
          for (final act in b.actions) {
            if (quests.length >= limit) return;
            add(tier, [(act, count)], prefix);
          }
        }
      }
      return;
    }
    for (final act in b.actions) {
      if (quests.length >= limit) return;
      for (final count in singleCounts[tier]!) {
        if (quests.length >= limit) return;
        for (final prefix in prefixes[tier]!) {
          add(tier, [(act, count)], prefix);
          if (quests.length >= limit) return;
        }
      }
    }
  }

  void addCombos(String tier, int limit) {
    for (final a1 in b.actions) {
      if (quests.length >= limit) return;
      for (final a2 in b.actions) {
        if (a1.event == a2.event) continue;
        if (quests.length >= limit) return;
        for (final c1 in doubleCounts[tier]!) {
          if (quests.length >= limit) return;
          for (final c2 in doubleCounts[tier]!) {
            if (quests.length >= limit) return;
            for (final prefix in prefixes[tier]!) {
              add(tier, [(a1, c1), (a2, c2)], prefix);
              if (quests.length >= limit) return;
            }
          }
        }
      }
    }
  }

  // Easy quests: short jobs for low money.
  addSingles('easy', easyTarget);
  addCombos('easy', easyTarget);
  // Medium quests: balanced jobs for balanced money.
  addSingles('medium', mediumTarget);
  addCombos('medium', mediumTarget);
  // Hard quests: big jobs for big money, fill the rest of the pool.
  addSingles('hard', questsPerBuilding);
  addCombos('hard', questsPerBuilding);

  if (quests.length != questsPerBuilding) {
    throw StateError(
      '${b.id} only produced ${quests.length} quests. Add more actions.',
    );
  }
  final ids = quests.map((q) => q['id']).toSet();
  if (ids.length != questsPerBuilding) {
    throw StateError('Duplicate ids in ${b.id}');
  }
  return quests;
}

void _writePool(File file, BuildingDef b, List<Map<String, dynamic>> quests) {
  final buffer = StringBuffer()
    ..writeln('{')
    ..writeln('  "building": "${b.id}",')
    ..writeln('  "name": ${jsonEncode(b.name)},')
    ..writeln('  "quests": [');
  for (var i = 0; i < quests.length; i++) {
    buffer.writeln(
      '    ${jsonEncode(quests[i])}${i == quests.length - 1 ? '' : ','}',
    );
  }
  buffer
    ..writeln('  ]')
    ..writeln('}');
  file.writeAsStringSync(buffer.toString());
  final easy = quests.where((q) => q['tier'] == 'easy').length;
  final medium = quests.where((q) => q['tier'] == 'medium').length;
  final hard = quests.where((q) => q['tier'] == 'hard').length;
  stdout.writeln(
    '${b.id}: ${quests.length} quests '
    '(easy $easy, medium $medium, hard $hard)',
  );
}

String _hintDescription(
  String kind,
  Map<String, String> hints,
  String tier,
  List<(Act, int)> steps,
  int money,
) {
  String hintFor((Act, int) s) {
    final hint = hints[s.$1.event] ?? s.$1.label;
    return s.$2 > 1 ? '$hint Do this ${s.$2} times.' : hint;
  }

  final first = hintFor(steps[0]);
  final hint = steps.length == 1
      ? first
      : '$first Then ${hintFor(steps[1])[0].toLowerCase()}'
            '${hintFor(steps[1]).substring(1)}';
  return '${tierWord[tier]} $kind mission. $hint Pays ₱$money.';
}

String _rideDescription(String tier, List<(Act, int)> steps, int money) =>
    _hintDescription('ride', rideHints, tier, steps, money);

String _worldDescription(String tier, List<(Act, int)> steps, int money) =>
    _hintDescription('town', worldHints, tier, steps, money);

void main() {
  final buildings = _buildings();
  final outDir = Directory('assets/data/quests/buildings');
  if (!outDir.existsSync()) outDir.createSync(recursive: true);

  var total = 0;
  for (final b in buildings) {
    final quests = _generatePool(
      b,
      (tier, steps, money) =>
          '${tierWord[tier]} job at ${b.name}. Pays ₱$money.',
    );
    _writePool(File('${outDir.path}/${b.id}.json'), b, quests);
    total += quests.length;
  }
  stdout.writeln('Total: $total quests in ${buildings.length} buildings');

  // Ride missions: one random bus/van mission can join the daily board. They
  // live in their own pool file so the bike and bus events stay separate from
  // the 21 building pools.
  const ride = BuildingDef('transport', 'Town Rides', rideActions);
  final rideQuests = _generatePool(ride, _rideDescription);
  _writePool(File('assets/data/quests/rides.json'), ride, rideQuests);
  stdout.writeln('Ride mission pool: ${rideQuests.length} quests');

  // Town Life missions: flashlight, umbrella, fountain walk, zero-stat help
  // scenes, vehicle hits and hail counts. One random unused Town Life mission
  // can join the daily board.
  const world = BuildingDef('world', 'Town Life', worldActions);
  final worldQuests = _generatePool(
    world,
    _worldDescription,
    spreadSingles: true,
  );
  _writePool(File('assets/data/quests/world.json'), world, worldQuests);
  stdout.writeln('Town Life mission pool: ${worldQuests.length} quests');
}
