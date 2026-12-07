# Ocean coastal foam test plan

## Visual checks
- Visit several ocean beaches and confirm foam follows the terrain/sea-level boundary rather than appearing across inland terrain.
- Walk across chunk boundaries and verify coastal foam joins without obvious gaps or doubled bands.
- Inspect coves, narrow inlets, and irregular shorelines for stable contour tracing.
- Check low camera angles for z-fighting and confirm the foam remains a subtle accent over the animated water.
- Verify river and pond shoreline foam from the earlier milestone remains unchanged.

## Mobile checks
- Compare Low, Medium, and High quality while viewing a long coastline.
- Watch chunk creation time and frame pacing; the shoreline contour samples terrain during chunk generation.
- Check first visibility for shader compilation stutter and memory growth during repeated chunk streaming.

## Scope and limitations
- Foam is a stylized procedural ribbon traced from terrain height crossings at sea level.
- It is not a simulated surf zone: no wave wash, wet sand, foam particles, tides, or water physics.
- Complex ambiguous contour cells use a simple deterministic pairing.
- Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
