# Underwater relic collection test plan

## Relic variety
- Explore several submerged ruins and harvest chests with the pickaxe.
- Confirm caches award Tidal Compass, Abyssal Urn, or Stone Tablet relics.
- Confirm each relic type increments its own backpack counter.
- Confirm duplicate relics increase the matching count.

## Collection journal
- Open the Discovery Journal.
- Verify the collection progress shows recovered relic types out of three and total relic count.
- Confirm unrecovered relics remain listed and marked as undiscovered.
- Confirm recovered relics show their counts and descriptions.
- Verify the existing discovered-landmark list and waypoint buttons still work.

## Persistence
- Save and reload the world after collecting at least one relic.
- Confirm inventory counts and journal progress are restored.
- Confirm harvested treasure caches remain depleted after reload.

## Mobile checks
- Check journal scrolling, text wrapping, and button access on the Galaxy A15.
- Confirm relic resource markers remain gold and unopened chests remain discoverable.
- Compare Low/Medium/High quality performance.

## Scope and limitations
- Each submerged ruin chest yields one relic selected from three types using the existing deterministic chunk random generator.
- Relics are collectible inventory items; this milestone does not add relic crafting bonuses, quests, or equipment effects.
- Godot parsing, runtime interaction, Android export, and Galaxy A15 profiling remain outstanding.
