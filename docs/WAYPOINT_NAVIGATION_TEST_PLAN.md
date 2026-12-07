# Waypoint navigation test plan

1. Create at least two named waypoints at different locations.
2. Open MAP and confirm the nearest waypoint is identified by name.
3. Confirm distance is shown in meters and decreases as you approach the waypoint.
4. Confirm compass bearing is shown in degrees and an eight-point compass direction (N, NE, E, SE, S, SW, W, NW).
5. Turn toward different directions and verify the map's player heading indicator changes independently of waypoint bearing.
6. Confirm a direction line points toward the nearest waypoint; when it is outside the local map, the indicator remains clamped to the map edge.
7. Move close enough that another waypoint becomes nearer; confirm the guidance target switches automatically.
8. Remove all waypoints; confirm navigation guidance disappears without errors.
9. Save, restart, and verify the guidance uses the saved waypoint coordinates.

## Notes
- Bearings are calculated from the game's world X/Z coordinates, not device GPS or magnetic sensors.
- The nearest waypoint is selected automatically; this milestone does not add manual waypoint selection.
- Godot parsing, runtime drawing, touch UI, and Android device behavior must still be verified in Godot and on-device.
