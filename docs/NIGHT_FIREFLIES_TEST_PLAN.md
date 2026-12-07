# Night fireflies test plan

## Day/night and weather
1. Load a world during daylight and confirm fireflies are hidden.
2. Allow the day/night cycle to reach night; confirm small green-gold glows appear around the player.
3. Confirm the lights drift gently and pulse rather than remaining static.
4. Set weather to rain; fireflies should hide.
5. Set weather to clear or overcast at night; fireflies should return.

## Graphics quality
- Low: 5 fireflies.
- Medium: 9 fireflies.
- High: 14 fireflies.
- Change graphics quality during play and confirm the count updates without leaving duplicate nodes.

## Regression and performance
- Confirm fireflies follow the player as chunks stream.
- Confirm no collision or resource interaction is introduced.
- Confirm the existing bird flock and weather/day-night systems remain active.
- Godot parsing, in-engine validation, Android export, and Galaxy A15 performance testing remain outstanding.
