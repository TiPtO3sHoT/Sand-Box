# Persistent map waypoint test plan

## Create and display waypoints
1. Open the MAP window and enter a waypoint name.
2. Tap MARK HERE; confirm a numbered marker appears at the player's current position and the waypoint list shows its name and X/Z coordinates.
3. Walk away and reopen the map; confirm the marker appears at the correct relative location while it is inside the local map range.
4. Add several waypoints and confirm each receives a distinct number.

## Remove and limit
1. Tap REMOVE LAST and confirm only the most recently added waypoint disappears.
2. Confirm the map and waypoint list update immediately.
3. Add waypoints until the 20-marker limit; confirm an additional marker is rejected without changing the list.
4. Confirm blank names are rejected and long names are shortened to the supported display length.

## Save compatibility
1. Open a world created before this update; confirm it still loads with an empty waypoint list.
2. Add named waypoints and tap SAVE WORLD (or allow app pause/close save).
3. Restart the same world and confirm waypoint names and positions remain.
4. Switch to another world; confirm markers do not leak between worlds.

## Scope and verification
- Waypoints are stored per world in save schema version 3; older schema v1/v2 saves remain readable and acquire an empty waypoint list.
- This milestone adds named saved points and map icons, not pathfinding, compass distance, or explored-area fog-of-war.
- Godot parsing, runtime UI behavior, save migration on device, Android export, and Galaxy A15 performance remain unverified until tested in Godot/on the phone.
