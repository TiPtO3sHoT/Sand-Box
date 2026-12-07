# World landmarks test plan

## Checks
1. Create a fresh world and explore beyond the starting area. Look for the Ancient Standing Stones formation: five rough stone pillars in a ring.
2. Confirm landmark placement is deterministic for a given world seed and differs between independently seeded worlds.
3. Approach within approximately 36 m. Confirm a gold P marker appears on the local map.
4. Move away, reopen the map, and confirm the discovered landmark remains listed as a map marker for that world.
5. Confirm unexplored terrain still hides the marker until the relevant area is explored.
6. Walk across chunk boundaries around a landmark. Confirm the formation does not duplicate or disappear while its owning chunk remains loaded.
7. Load a pre-existing schema-version-5 save. Confirm it loads with no discovered landmarks and saves normally in schema version 6.

## Device validation
Run in Godot and on the target Android phone. This change has not been runtime-tested or profiled in this environment.
