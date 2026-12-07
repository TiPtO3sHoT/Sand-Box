# Landmark variety test plan

## Generation and determinism
1. Start two new worlds using the same seed and explore matching coordinates.
2. Confirm landmark type and placement match between both worlds.
3. Explore multiple 256 m world cells and confirm the three landmark types can appear.
4. Confirm each landmark is created only by its owning chunk and does not duplicate at chunk boundaries.

## Visuals and collision
- Standing Stones retain their five-pillar formation and solid collision.
- Abandoned Campsite shows a cold ash ring, surrounding stones, and crossed logs.
- Mineral Outcrop shows a cluster of blue/violet mineral spires and a supporting rock base.
- Walk into each structure and confirm collision prevents passing through solid pieces.

## Discovery and persistence
- Approach each type within 36 m and confirm the journal records the correct name and type.
- Confirm discovered locations remain in the journal after save/reload.
- Confirm all discovered landmarks use the existing gold P map marker and remain hidden until discovered and explored.

## Performance
- Check chunk creation and traversal on Low, Medium, and High graphics settings.
- On the target Android device, watch for frame-time spikes while landmark-containing chunks load.

## Validation boundary
Source-level integration only. Godot parsing/runtime, Android export, and Galaxy A15 performance testing remain required.
