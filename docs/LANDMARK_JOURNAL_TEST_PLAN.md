# Landmark journal test plan

## Setup
1. Import the project in Godot 4.x and run the main scene.
2. Explore until an Ancient Standing Stones landmark is discovered (within 36 m).

## Checks
- Open JOURNAL and confirm the discovered landmark name, type, and world X/Z coordinates appear.
- Confirm an empty journal gives a helpful exploration message before any landmark is discovered.
- Select SAVE WAYPOINT and confirm the HUD reports success.
- Open MAP and confirm the saved waypoint is listed and appears as a waypoint marker.
- Confirm the waypoint points to the landmark coordinates, not the player's current position.
- Save and reload the world; confirm both the landmark discovery and waypoint remain.
- Add waypoints until the 20-waypoint limit; confirm the journal reports the limit without changing saved data.
- Verify older worlds with no discovered landmarks still load and show the empty journal state.
- On the target Android device, check the journal scroll area, button reachability, and layout in portrait and landscape.

## Current validation boundary
This change is source-reviewed only. Godot parsing, runtime interaction, Android export, and Galaxy A15 device behavior must still be tested in Godot.
