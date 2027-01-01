# AI instructions for LifeTrail

## Quest data rule (always follow)

The game's Mission Log is driven by per-building quest pools stored as JSON in
`assets/data/quests/buildings/<building>.json`. Bus and van ride missions live
in `assets/data/quests/rides.json`; the daily board adds one random unused ride
mission each morning.

- Every building must keep **exactly 1000 quests** in its JSON file.
- Every quest is tied to a real activity of that building through its
  `objectives[].event` key:
  - `venue.<building>.<actionId>` for building actions
  - `venue.<building>.daily` for the building's daily board task
  - `venue.<building>.event`, `.job`, `.chalk`, `.challenge` for feature boards
  - `activity.<activityId>` for Home activities
  - `ride.<action>` for passenger vehicle rides (`ride.hail`, `ride.finish`,
    `ride.bus`, `ride.van`, `ride.stop_early`, `ride.fountain`)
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
  mission pool `assets/data/quests/rides.json` (1000 quests). Keep the total at
  1000 per building and 1000 in the ride pool. Do not edit the generated JSON
  by hand unless you also keep the generator and the totals in sync.
- New events must be recorded in code with `GameState.recordEvent(...)` so
  quest steps advance when the player does the activity.
