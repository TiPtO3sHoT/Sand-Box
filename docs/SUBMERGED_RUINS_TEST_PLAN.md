# Submerged ruins test plan

## Procedural placement
- Explore multiple world seeds and confirm submerged ruins appear only on seabed terrain at least 2.5 m below sea level.
- Confirm candidates are skipped near the river corridor and are generated only by their owning chunk.
- Revisit the same coordinates with the same seed and confirm stable placement.
- Inspect chunk edges for duplicate or clipped structures.

## Discovery and journal
- Swim within the existing 36 m landmark discovery radius and confirm the journal records “Submerged Stone Ruins”.
- Confirm discovery persists after saving and reopening the world.
- Save a waypoint from the journal and verify it points to the ruin's X/Z coordinates.
- Confirm the existing land landmark entries and waypoint controls remain unchanged.

## Visual and mobile checks
- Inspect the broken pillars, fallen lintel, and scattered blocks from several underwater distances.
- Check visibility under shallow/deep tint and caustic lighting.
- Profile chunk creation and rendering on Low/Medium/High, especially when multiple ruins are near chunk boundaries.

## Validation limits
- Source-level implementation only. Godot parsing, in-engine visual/discovery validation, Android export, and Galaxy A15 profiling remain outstanding.
