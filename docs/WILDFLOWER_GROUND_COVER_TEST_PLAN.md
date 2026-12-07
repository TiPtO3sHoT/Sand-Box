# Wildflower ground-cover test plan

## Placement and appearance
1. Explore several chunks and confirm sparse flower patches appear in suitable grassy areas.
2. Confirm flowers are absent or reduced on steep slopes, near shorelines, and in cold/high terrain.
3. Move between chunks and revisit them; placement should remain deterministic for the same world seed.
4. Sculpt terrain and confirm regenerated terrain remains playable; flowers are static scenery and are regenerated with chunk creation.

## Graphics quality
- Low: 10 placement attempts per chunk.
- Medium: 22 placement attempts per chunk.
- High: 34 placement attempts per chunk.
- Change quality and confirm chunks regenerate with the selected density.

## Regression and performance
- Confirm terrain collision, trees, grass, rocks, rivers, lakes, and resource nodes remain present.
- Confirm flowers have no collision and do not add per-frame animation.
- Godot parsing, in-engine validation, Android export, and Galaxy A15 profiling remain outstanding.
