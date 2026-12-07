# Animated water surface test plan

## Visual checks
- Visit the ocean, a river segment, and a seeded pond; confirm each surface shows slow, subtle moving ripples.
- Check that the river and pond retain their existing outlines and do not show obvious gaps at chunk boundaries.
- View water at shallow and grazing camera angles; confirm the surface remains readable and not excessively bright.
- Check dawn, midday, dusk, and night for acceptable water tint under changing sunlight and sky colors.
- Confirm terrain and shoreline remain visible through the transparent water material.

## Mobile checks
- Test Low, Medium, and High quality on the target Android device.
- Watch frame pacing while moving across multiple water chunks; compare with the previous build.
- Check for shader compilation stutter on first water visibility.
- Confirm no water mesh adds collision or changes player movement.

## Known limitations
- Ripples are procedural shader patterns, not simulated fluid or geometry-based waves.
- No swimming, buoyancy, water interaction, foam simulation, reflections, or underwater rendering is included.
- Godot shader compilation, visual validation, Android export, and Galaxy A15 profiling must be performed in-engine.
