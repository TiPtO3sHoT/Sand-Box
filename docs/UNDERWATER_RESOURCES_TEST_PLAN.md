# Underwater resource test plan

## Generation and placement
- Visit ocean-floor terrain below the waterline and look for small sea-glass, copper, and rare pearl deposits.
- Confirm deposits are seeded consistently for the same world seed and chunk coordinates.
- Confirm deposits are not placed in the river corridor or on shallow/above-water terrain.
- Check chunk boundaries for duplicate or missing deposits.

## Harvesting and inventory
- Use the shovel on sea glass and confirm it adds to the sea_glass backpack count.
- Use the pickaxe on copper ore and pearls; confirm the required-tool feedback for the wrong tool.
- Confirm each successful harvest removes the deposit and updates the matching inventory counter.
- Leave and reload the chunk/world; harvested deposit IDs should remain depleted.

## Discovery and mobile performance
- Confirm existing proximity discovery can reveal the new resource types on the map.
- Check that map markers and legend remain legible for the new resource names.
- Profile Low/Medium/High presets on the target phone; deposits are simple resource nodes but add up to two spawn attempts per chunk.

## Validation limits
- Source-level changes only. Godot parsing, in-engine generation/harvesting, Android export, and Galaxy A15 profiling remain outstanding.
