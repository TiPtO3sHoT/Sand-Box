# Terra river and landform verification

Godot parsing, Android export, and runtime behavior have not yet been verified in this environment.

## Procedural generation
- [ ] Same world seed produces the same river path and terrain.
- [ ] Different seeds produce different river meanders.
- [ ] River channel remains below its water surface and blends into banks without obvious vertical walls.
- [ ] River mesh joins cleanly across chunk boundaries.
- [ ] River remains visible while crossing positive and negative chunk coordinates.
- [ ] Trees and grass do not spawn in the river channel.
- [ ] Existing terrain sculpt edits, paint, and saved worlds still load correctly after the terrain formula change.
- [ ] Check that the existing sea-level water plane and river do not produce distracting overlap.

## Galaxy A15
- [ ] Compare chunk generation time and frame pacing with the previous build.
- [ ] Check transparency sorting and water visibility from both camera modes.
- [ ] Confirm no memory or thermal regression during a 10-minute walk along the river.
