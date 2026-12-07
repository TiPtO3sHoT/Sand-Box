# Terra development roadmap

## Milestone 1 — Android foundation
- [x] Godot project configuration using mobile-friendly GL Compatibility.
- [x] Procedural terrain prototype with collision.
- [x] Placeholder player, camera pivot, and basic mobile HUD.
- [ ] Import and run in Godot; resolve engine-version or device issues.
- [ ] Android export and on-device performance baseline.

## Milestone 2 — World engine
- [ ] Stream terrain in chunks around the player.
- [ ] Add biomes, erosion-shaped landforms, rivers, lakes, and coastlines.
- [ ] Add geology layers and resource deposits.
- [ ] Add vegetation placement and distance-based LOD.
- [ ] Seeded procedural worlds plus persistent named worlds.

## Milestone 3 — Survival interactions
- [x] Short-range resource targeting and harvest interaction.
- [x] Starter axe and shovel selection; keyboard E and mobile Gather control.
- [x] Backpack counters and deterministic terrain resource deposits.
- [ ] Tree harvesting, digging deformation, material feedback, and sound.
- [ ] Pickaxe and ore extraction; save gathered inventory between sessions.

## Milestone 4 — Creation engine
- [ ] Terrain sculpt, move, erase, replace, and paint operations.
- [ ] Object placement at variable precision and scale.
- [ ] Undo/redo history and edit transaction model.
- [ ] Efficient local detail with coarser distant geometry.

## Milestone 5 — Inventory and persistence
- [ ] Organized expandable backpack and crafting.
- [ ] Map, flashlight, save/resume, world list, and delete-world flow.
- [ ] Versioned save format and recovery safeguards.

## Milestone 6 — Visual polish and optimization
- [ ] Lifelike female character model, rig, animation, and customization.
- [ ] PBR materials, foliage, water, weather, and day/night cycle.
- [ ] Profile CPU, GPU, memory, thermals, and battery on Galaxy A15.
- [ ] Tune quality presets and safe mobile defaults.

## Performance rule
Do not render microscopic detail across the entire world simultaneously. Keep high-frequency detail near the player, use chunked geometry and LOD at distance, and represent far terrain efficiently. Profile each quality tier on the target phone before increasing world complexity.
