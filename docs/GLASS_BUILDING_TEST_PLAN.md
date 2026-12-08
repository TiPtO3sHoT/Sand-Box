# Glass building validation

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Glass is a known block and inventory item in new and old saves.
- One sand and one coal smelt into one glass block.
- Smelting consumes exactly one sand and one coal.
- Glass has alpha transparency and a cool tinted material.
- Glass can be selected and placed in a streamed chunk.
- The glass block ID is stored in the world edit save and restored on load.

## Manual Android checks

1. Collect sand and coal and place a furnace.
2. Smelt sand into glass.
3. Place glass beside opaque blocks and build a window.
4. Check that terrain and objects remain visible through the glass.
5. Save, exit, and reload; confirm the window remains intact.

## Mobile rendering notes

Glass uses alpha transparency and a low-roughness material. Validate sorting and overdraw on the target Android device; avoid building very large overlapping transparent walls.
