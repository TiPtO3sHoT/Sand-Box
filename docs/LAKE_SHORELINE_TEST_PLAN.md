# Terra lake and shoreline verification

Godot parsing, Android export, and runtime behavior have not yet been verified in this environment.

## Procedural generation
- [ ] The same seed places ponds in the same locations with the same radii and water levels.
- [ ] Different seeds produce different pond placements and basin shapes.
- [ ] Ponds appear only in suitable inland elevations and do not overlap the main river corridor.
- [ ] Basin floors sit below the lake surface and rise smoothly toward the shoreline.
- [ ] Water surfaces remain inside the shoreline and do not form square edges.
- [ ] Lake surfaces join cleanly when a pond crosses a chunk boundary.
- [ ] Ponds render correctly across positive and negative chunk coordinates.
- [ ] Existing sculpt edits, paint, placed structures, and saved worlds still load.
- [ ] The sea-level ocean, river, and pond surfaces do not produce distracting overlap.

## Galaxy A15
- [ ] Compare chunk generation time and frame pacing against the river-only build.
- [ ] Check water transparency sorting from both camera modes.
- [ ] Walk around and across pond shorelines; verify no visible terrain/water gaps.
- [ ] Run for 10 minutes and monitor memory, heat, and battery use.
