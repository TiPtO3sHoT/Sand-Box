# Terra voxel-planet terrain architecture

Status: integrated first playable voxel-world path. Deterministic planetary density, editable chunks, cave meshing, chunk collision, bounded runtime streaming, radial player gravity outside the ship, shovel/pickaxe voxel excavation, and per-world sparse voxel edit persistence are implemented. New worlds select voxel mode; pre-existing saves without that field remain on the legacy path. Full center-of-planet traversal, construction, fluids, wildlife, final character art, and Galaxy A15 performance certification remain incomplete.

## Decision

Terra will move from its current X/Z heightfield as the long-term terrain foundation to a custom, editable 3D voxel-density world. Minecraft is a gameplay and systems reference (world freedom, procedural terrain, mining, crafting, building), not a code or asset source. Terra will not copy Minecraft code, art, textures, sounds, names, or proprietary content.

The target is a spherical planetary world with continuous surface exploration, real underground excavation, and Terra's own realistic science-fiction presentation.

## Why the current terrain must not be extended

`scripts/world_streamer.gd` currently generates a 2D heightfield and stores edits as X/Z height deltas. That representation cannot contain a tunnel, overhang, vertical shaft, enclosed cavern, or branching underground network. Raising `MAX_DIG_DEPTH` only makes a deeper depression; it does not create volumetric terrain.

The current heightfield remains the compatibility path for existing saves until the new terrain has passed its acceptance tests. It must not be silently reinterpreted as voxel terrain.

## Target architecture

### 1. Planet coordinate system

- Each planet has a stable seed, radius, gravity parameters, atmosphere profile, and geology profile.
- Use a cube-sphere mapping (six consistently oriented cube faces projected onto a sphere) as the initial planetary address space. This avoids the singularity and extreme distortion of a latitude/longitude grid at the poles.
- Every terrain sample is evaluated in a deterministic planet-local 3D coordinate system. Adjacent face and chunk borders must resolve to identical sample positions.
- Gravity is radial: direction is from the player toward the planet center. Player movement, camera orientation, vehicles, dropped objects, and construction alignment must all use the same gravity frame.
- Keep planet-local coordinates separate from floating-origin/world-render coordinates so large planets do not lose precision.

### 2. Volumetric terrain and geology

- Represent solid/empty space with a signed density field sampled on a regular 3D grid. A positive density is solid; a negative density is empty. Store a material ID with the solid samples or cells.
- Generate the base planetary shell from radius plus deterministic seeded macro terrain, then carve deterministic cave systems from 3D geological fields. Caves must be actual empty volume connected to the surface or to other caverns, not painted dark areas.
- Geological strata and mineral distributions depend on depth, biome, temperature, pressure, and seed. Deposits must be reproducible at the same planet seed and coordinates.
- Terrain edits alter 3D density/material data. Mining removes material; construction adds material. Both operations must affect collision, visibility, resource yields, and save data consistently.
- Water, magma, gas pockets, and underground lakes are separate simulated volumes/material systems layered on top of the solid terrain, not special cases in the surface heightmap.

### 3. Chunking, meshing, and collision

- Initial mobile chunk target: 16 x 16 x 16 cells with a one-sample border/halo for neighbor-aware meshing. Treat this as a starting profile to measure, not a guaranteed performance budget.
- Generate visible surfaces from density data with a tested isosurface mesher (marching cubes or surface nets). The mesher must handle enclosed caves and overhangs.
- Neighboring chunks must share identical border samples and normals. Add seam tests for all six cube-sphere face boundaries and ordinary chunk boundaries.
- Generate collision separately from render geometry, at lower detail where safe. Rebuild only affected chunks and their neighbors after edits.
- Stream chunks around the player and ship using distance/visibility priority, a bounded job queue, and cancellation of obsolete work. Never generate an entire planet synchronously.
- Begin with one terrain LOD and conservative chunk distances. Add LOD transitions only after seam-safe transitions and mobile profiling are available.

### 4. Persistence and compatibility

- Existing schema-version-9 worlds remain readable and playable on the legacy heightfield path.
- Do not convert, overwrite, or delete existing worlds as part of the terrain rollout.
- New voxel saves use a versioned terrain section containing planet identity/configuration and sparse edits keyed by stable planet face/chunk/local-sample coordinates. The deterministic base density is regenerated from the seed; only player changes and non-deterministic simulation state need persistence.
- Save edits atomically through the existing backup/recovery mechanism. Validate malformed, oversized, and out-of-range edit records before applying them.
- A world is not switched to voxel terrain until its planet metadata, player spawn, ship landing site, collision, and save/load round-trip all pass tests.

### 5. Gameplay integration

- Shovel, pickaxe, drill, and scanner call one terrain interaction API. The API returns the affected material, removed volume, tool wear/energy cost, and resource yield.
- Mining must reject empty-space hits and invalid tools without changing terrain or inventory.
- Resource awards occur only after a successful terrain edit. Inventory and terrain save state must remain consistent.
- Building uses the same density/material representation and must support foundations, tunnels, doors, supports, power conduits, elevators, and habitat modules.
- Depth systems query actual radial depth and local geology for temperature, pressure, radiation, gas, water, and magma hazards.
- Surface/underground transitions remain in the same world and preserve gravity, coordinates, and player/ship state.

## Mobile performance rules

- The Android low preset is the release baseline. Start with a small chunk radius, bounded background generation, low-detail collision, and conservative texture/material counts.
- Pool chunk buffers and meshes where practical; avoid per-voxel scene nodes.
- Do not create one physics body per block. Use chunk-level collision meshes and update them only when required.
- Track frame time, active render chunks, active collision chunks, queued generation jobs, mesh rebuild time, and memory estimates in diagnostics.
- Do not claim Galaxy A15 certification from desktop CI. The device must be profiled on the actual Samsung Galaxy A15 SM-A156U before raising default quality or chunk radius.

## Delivery gates (all required)

1. **Data determinism:** identical seed and coordinates produce identical density/material samples; distinct seeds produce meaningfully different geology.
2. **Meshing:** a test volume with a solid shell, enclosed cavity, open tunnel, overhang, and vertical shaft produces correct visible surfaces and no chunk cracks.
3. **Collision:** player can enter and traverse a generated cave; collision matches the visible terrain within a documented tolerance.
4. **Editing:** mine sideways, downward, and upward; create a connected tunnel; remove a wall; place material; save and reload with the geometry unchanged.
5. **Spherical behavior:** walk across a cube-face boundary and around the planet; radial gravity remains stable and camera/player orientation does not snap.
6. **Gameplay:** resource yields, inventory, tool costs, crafting, building, and hazards respond to the same terrain state.
7. **Regression:** launcher, ship, existing world saves, world library, and current save-recovery tests continue to pass.
8. **Android:** APK export succeeds; install and playtest on the Galaxy A15; capture frame-time and memory evidence before declaring the low preset ready.

## Migration sequence

1. [x] Add and test the deterministic planet coordinate and density model without replacing the live world.
2. [x] Add CPU-side chunk storage, cross-chunk border sampling, spherical edits, and sparse edit serialization tests.
3. [x] Add chunk surface meshing, seam validation, and a chunk scene wrapper that builds static collision from generated geometry.
4. [x] Add bounded runtime chunk streaming and wire new worlds into the voxel planet path alongside the existing ship/player scene.
5. [x] Route shovel/pickaxe excavation through the voxel edit API, preserve sparse edits in world saves, and apply radial player gravity outside the ship. Full construction and depth-hazard systems remain future work.
6. Add planetary biomes, caves, underground water/magma, and larger geological features.
7. Make voxel planets the default for newly created worlds only after all delivery gates pass. Keep legacy saves supported.
8. Replace placeholder character visuals and upgrade surface assets/materials as a separate art pipeline, without coupling art readiness to terrain correctness.

## Explicit non-goals for the first voxel milestone

- No promise of an infinite or literally unlimited planet.
- No whole-planet voxel mesh or synchronous planet generation.
- No claim that the first milestone includes a finished character, all biomes, wildlife, vehicles, or a full planetary core simulation.
- No unverified third-party voxel plugin dependency. Any dependency must be checked for Godot 4.3, GL Compatibility, Android export binaries, license, and maintenance before adoption.
