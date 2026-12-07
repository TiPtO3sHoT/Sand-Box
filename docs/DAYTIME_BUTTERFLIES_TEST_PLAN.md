# Daytime butterflies test plan

## Day and weather behavior
1. Load a world during daylight with clear or overcast weather; confirm butterflies flutter near the player.
2. Confirm wings animate and flight paths drift rather than remaining fixed.
3. Allow the day/night cycle to reach night; butterflies should hide.
4. Set rain during daylight; butterflies should hide.
5. Return to clear or overcast daylight; butterflies should return.

## Graphics quality
- Low: 2 butterflies.
- Medium: 4 butterflies.
- High: 6 butterflies.
- Change quality during play and confirm counts update without duplicate instances.

## Regression and performance
- Confirm bird flocks, fireflies, weather, and world time continue working.
- Confirm butterflies have no collision, harvesting, or save data.
- Godot parsing, in-engine validation, Android export, and Galaxy A15 profiling remain outstanding.
