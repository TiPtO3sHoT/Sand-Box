# Resource discovery map test plan

## Goal
Confirm that nearby harvestable resources are revealed on the local exploration map without exposing resources across unexplored regions.

## Checks
1. Start a new world and open MAP. Confirm the map still shows discovered terrain, waypoint markers, and nearest-waypoint guidance.
2. Walk toward a harvestable tree. Within approximately 24 world meters, confirm a green resource dot appears when the map refreshes.
3. Approach stone, sand, clay, coal, iron ore, gold ore, and crystal deposits. Confirm each discovered node receives its matching map color.
4. Move away from the area and return. Confirm discovered resource markers remain saved for that world.
5. Harvest a marked resource with the correct tool. Confirm its map dot disappears after the map refreshes.
6. Switch to another world and confirm its resource discoveries are independent.
7. Confirm distant resources that have not been approached do not appear on the map.
8. Load a pre-existing schema-version-4 world. Confirm it opens normally with an empty resource-discovery list, then saves as schema version 5 after a normal save.

## Expected behavior
- Discovery is proximity-based (24 m), checked once per second.
- Resource discovery data is stored per world and capped at 2,000 entries.
- The map only draws currently active discovered resources inside its local view.
- The resource map is an informational marker layer; it does not change harvesting, resource spawn, or world generation.

## Device validation still required
Run the checks in Godot and on the target Android device. This change has not been runtime-tested in this environment.
