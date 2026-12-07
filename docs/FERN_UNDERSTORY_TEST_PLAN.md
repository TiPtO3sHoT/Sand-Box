# Fern understory test plan

## Placement and appearance
1. Explore multiple chunks and look for small fern-like clusters in moist, gentle terrain.
2. Confirm each cluster has several radiating green fronds and sits on the terrain surface.
3. Confirm placement is reduced on steep slopes, near shorelines, and in colder/high terrain.
4. Revisit chunks and confirm the same world seed produces the same placement.

## Graphics quality
- Low: 6 placement attempts per chunk.
- Medium: 14 placement attempts per chunk.
- High: 22 placement attempts per chunk.
- Change quality and confirm chunks rebuild with the selected density.

## Regression and performance
- Confirm existing grass, flowers, trees, rocks, and resource nodes remain.
- Confirm fern geometry has no collision and no per-frame processing.
- Godot parsing, in-engine validation, Android export, and Galaxy A15 profiling remain outstanding.
