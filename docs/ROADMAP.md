# Terra development roadmap

## Milestone 1 — Android foundation
- [x] Godot project configuration using mobile-friendly GL Compatibility.
- [x] Procedural terrain prototype with collision.
- [x] Placeholder player, camera pivot, and basic mobile HUD.
- [ ] Import and run in Godot; resolve engine-version or device issues.
- [ ] Android export and on-device performance baseline.

## Milestone 2 — World engine
- [x] Stream terrain in chunks around the player.
- [ ] Add biomes, erosion-shaped landforms, rivers, lakes, and coastlines.
- [ ] Add geology layers and resource deposits.
- [ ] Add vegetation placement and distance-based LOD.
- [x] Seeded procedural terrain is restored from a saved world seed.

## Milestone 3 — Survival interactions
- [x] Short-range resource targeting and harvest interaction.
- [x] Starter axe, shovel, and pickaxe selection; keyboard E and mobile tool control.
- [x] Backpack counters and deterministic terrain resource deposits.
- [x] Initial shovel terrain digging with smooth falloff and in-memory chunk edit retention.
- [x] Backpack inventory persists between sessions.
- [ ] Persist harvested tree and resource-node depletion.
- [ ] Material feedback, sound, and digging impact effects.

## Milestone 4 — Creation engine
- [ ] Terrain sculpt, move, erase, replace, and paint operations.
- [ ] Undo/redo history and edit transaction model.
- [ ] Object placement at variable precision and scale.
- [ ] Efficient local detail with coarser distant geometry.

## Milestone 5 — Inventory and persistence
- [ ] Organized expandable backpack and crafting.
- [ ] Map, flashlight, world list, and delete-world flow.
- [x] Versioned single-world save file with last-known-good backup.
- [x] Manual save button and save on app pause/close.
- [ ] Multiple named worlds and save-management UI.

## Milestone 6 — Visual polish and optimization
- [ ] Lifelike female character model, rig, animation, and customization.
- [ ] PBR materials, foliage, water, weather, and day/night cycle.
- [ ] Profile CPU, GPU, memory, thermals, and battery on Galaxy A15.
- [ ] Tune quality presets and safe mobile defaults.

## Performance rule
Do not render microscopic detail across the entire world simultaneously. Keep high-frequency detail near the player, use chunked geometry and LOD at distance, and profile each quality tier on the target phone before increasing world complexity.
