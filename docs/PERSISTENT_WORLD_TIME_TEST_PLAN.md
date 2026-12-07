# Persistent world time test plan

## Migration and defaults
1. Open a world created before schema v8.
2. Confirm it loads without errors and starts at the default morning time (06:00).
3. Save and confirm the save schema is v8 with a normalized day_clock value between 0 and 1.

## Persistence
1. Let the world run until the HUD clock has advanced noticeably.
2. Use SAVE WORLD, close/reopen the game, and verify the same time-of-day phase returns.
3. Repeat using app pause/backgrounding to verify pause-save captures the clock.
4. Create a second world and confirm it has an independent morning start.
5. Advance and save World B, switch back to World A, and verify their times remain independent.

## Regression
- Confirm the sun rotation, sun warmth, ambient illumination, and weather-adjusted lighting continue smoothly after loading.
- Confirm the clock displays 12-hour time correctly at midnight/noon and rolls over at 24:00.
- Confirm all previous save fields (weather, landmarks, discoveries, waypoints, inventory, terrain) remain intact.

## Not yet validated
Godot parsing, save migration, Android export, and Galaxy A15 testing remain required.
