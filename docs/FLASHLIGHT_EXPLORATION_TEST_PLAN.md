# Flashlight and exploration-memory test plan

## Flashlight crafting and use
1. Gather 2 wood, 3 iron ore, and 1 crystal.
2. Open BAG / CRAFT and craft one flashlight.
3. In EQUIPMENT, tap FLASHLIGHT ON / OFF; confirm a focused cool-white beam follows the view.
4. Toggle it off and on repeatedly; confirm the flashlight remains in inventory and is reusable.
5. Try toggling without a crafted flashlight; confirm a clear message and no equipment appears.
6. Compare Low, Medium, and High quality settings; confirm the flashlight works without adding dynamic shadows.

## Discovery map
1. Start a new world and open MAP; confirm unexplored cells are dark.
2. Walk around; confirm cells reveal in the map around the player's path.
3. Move far enough to discover multiple cells; verify previously discovered cells remain visible when walking away.
4. Confirm waypoint markers still draw over discovered terrain and are not hidden by the fog overlay.
5. Save the world, restart it, and confirm discovered cells remain revealed.
6. Switch to a different world; confirm its discovery history is independent.
7. Open an older v1/v2/v3 world; confirm it loads with an initially empty discovery history and can save as v4.

## Scope and verification
- Discovery uses a 16 m grid and records cells entered by the player; it is not line-of-sight visibility or a detailed surveyed map.
- The flashlight is reusable and currently has no battery/fuel simulation.
- Discovery is written to disk on manual save and application pause/close, not continuously on every cell transition.
- Godot parsing, lighting behavior, save migration, Android export, and Galaxy A15 runtime/performance remain unverified until tested in Godot/on-device.
