# Woodland shrub test plan

## Placement and appearance
1. Explore several chunks and confirm compact, dark-green shrub clumps appear on suitable terrain.
2. Confirm occasional muted berry accents are visible without dominating the foliage.
3. Confirm shrubs avoid steep slopes, shorelines, and colder/high terrain.
4. Revisit chunks and confirm placements remain deterministic for the same seed.

## Graphics quality
- Low: 4 placement attempts per chunk.
- Medium: 7 placement attempts per chunk.
- High: 10 placement attempts per chunk.
- Change quality and confirm rebuilt chunks use the selected density.

## Regression and performance
- Confirm existing trees, grass, wildflowers, ferns, rocks, water, and resources remain.
- Confirm shrub crowns and accents are MultiMesh batches with no collision or per-frame updates.
- Godot parsing, in-engine validation, Android export, and Galaxy A15 profiling remain outstanding.
