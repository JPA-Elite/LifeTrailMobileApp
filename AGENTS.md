# AI instructions for LifeTrail

## Quest data rule (always follow)

The game's Mission Log is driven by per-building quest pools stored as JSON in
`assets/data/quests/buildings/<building>.json`. Bus and van ride missions live
in `assets/data/quests/rides.json` and Town Life missions live in
`assets/data/quests/world.json`; the daily board adds one random unused ride
mission and one random unused Town Life mission each morning.

- Every building must keep **exactly 1000 quests** in its JSON file.
- Every quest is tied to a real activity of that building through its
  `objectives[].event` key:
  - `venue.<building>.<actionId>` for building actions
  - `venue.<building>.daily` for the building's daily board task
  - `venue.<building>.event`, `.job`, `.chalk`, `.challenge` for feature boards
  - `activity.<activityId>` for Home activities
  - `ride.<action>` for passenger vehicle rides (`ride.hail`, `ride.finish`,
    `ride.bus`, `ride.van`, `ride.stop_early`, `ride.fountain`)
  - `flashlight.<action>` for the flashlight (`flashlight.on`, `flashlight.5s`,
    `flashlight.15s`, `flashlight.30s`, `flashlight.60s`)
  - `umbrella.rain` for using the umbrella in rain
  - `fountain.walk_<n>s` for walking around the Billboard Fountain
    (`fountain.walk_10s`, `fountain.walk_20s`, `fountain.walk_30s`,
    `fountain.walk_60s`)
  - `emergency.<stat>` for finishing a zero-stat help scene
    (`emergency.health`, `emergency.energy`, `emergency.happiness`)
  - `crash.<vehicle>` for vehicle hits (`crash.bicycle`, `crash.ebike`,
    `crash.tractor`, `crash.bus`, `crash.public_bus`, `crash.minibus`,
    `crash.truck`, `crash.ambulance`, `crash.fire_truck`, `crash.van`,
    `crash.car`, `crash.any`)
  - `atm.<action>` for ATM use (`atm.open`, `atm.withdraw`, `atm.deposit`,
    `atm.change_pin`, `atm.transaction`)
- Difficulty tiers: `easy` pays low money (about ₱30-50), `medium` pays a
  balanced amount (about ₱85-160), `hard` pays big money (about ₱200-490) and
  has `requiresCompleted: 2` so it unlocks after 2 completed quests.
- The daily board adds at most 5 quests per day (2 easy, 2 medium, 1 hard). A
  completed quest stays in the Completed tab and is never offered again. An
  unfinished quest stays until it is completed.
- **When you add a new feature or activity to a building, you must also record
  it as quests in that building's quest data.** Add the new action (event key,
  label, short title) to `tools/generate_building_quests.dart`, then run:

  ```bash
  dart run tools/generate_building_quests.dart
  ```

  This rewrites all 21 building files with 1000 quests each, plus the ride
  mission pool `assets/data/quests/rides.json` (1000 quests) and the Town Life
  mission pool `assets/data/quests/world.json` (1000 quests). Keep the total at
  1000 per building, 1000 in the ride pool and 1000 in the Town Life pool. Do not
  edit the generated JSON by hand unless you also keep the generator and the
  totals in sync.
- New events must be recorded in code with `GameState.recordEvent(...)` so
  quest steps advance when the player does the activity.
