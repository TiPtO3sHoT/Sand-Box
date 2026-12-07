# Tree canopy variation test plan

## Determinism and streaming
- Start a world with a fixed seed and note several nearby tree silhouettes and foliage tones.
- Walk far enough to unload their chunks, then return; each tree should retain the same appearance and persistent ID.
- Reopen the same saved world and verify the same tree placements and visual variants.

## Visual quality
- Compare nearby trees: trunks should vary modestly in height and thickness; crowns should vary in width and height, with a secondary overlapping lobe and subtle green variation.
- Check that no canopy lobe appears detached or excessively offset from its trunk.
- At 34–92 m, verify the single-crown distant representation remains visible.
- Beyond 92 m, verify the existing hidden LOD behavior remains unchanged.

## Gameplay and mobile
- Confirm the tree collision remains centered and the axe harvest interaction still works.
- Confirm harvested trees remain depleted after save/reload.
- Compare Low, Medium, and High presets for frame pacing, memory, and thermal behavior on the target Galaxy A15.

## Validation status
This change has not yet been parsed or run in Godot. Complete the checks above in Godot 4.x before treating the visuals or performance as validated.
