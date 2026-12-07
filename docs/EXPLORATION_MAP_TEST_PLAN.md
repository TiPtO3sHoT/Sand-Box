# Exploration map test plan

## Open and close
1. Launch a world and tap MAP on the mobile HUD.
2. Confirm the map opens as a separate window and can be closed with CLOSE MAP or the window close control.
3. Confirm the live map remains centered on the player while walking and looking around.

## Map content
1. Confirm north is at the top and the player marker stays in the center.
2. Walk toward a river and confirm the blue river corridor appears in the correct relative direction.
3. Walk between lowlands, shorelines, and high terrain; confirm terrain colors change with sampled elevation.
4. Confirm the coordinate readout changes as the player moves.
5. Compare visible landmarks and shoreline direction against the 3D world; map cells represent sampled local terrain, not a surveyed road map.

## Mobile performance and layout
- Open the map on the Galaxy A15 and check that it renders without stalling the game.
- Leave the map open while moving; verify redraw cadence remains smooth enough and the marker stays centered.
- Check the MAP button does not overlap the backpack, quality, creation, or world buttons on supported screen sizes.

## Current scope
- This is a live local-area map covering roughly 155 m across, centered on the player.
- It does not yet retain explored areas, place custom waypoints, show resource icons, or support zoom/pan.
- Godot is not installed in the implementation environment; script parsing, in-engine drawing, Android export, and Galaxy A15 performance remain unverified.
