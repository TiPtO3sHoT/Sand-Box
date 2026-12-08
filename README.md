# Terra

Terra is an Android-first realistic 3D open-world survival and creation sandbox, built with Godot 4.x and initially targeting the Samsung Galaxy A15 (SM-A156U).

## Foundation included
- Procedural noise-based terrain mesh and collision.
- In-game terrain raise/lower/flatten/smooth and surface paint tools.
- Undo/redo for terrain, paint, and structure placement; persistent foundations, walls, and pillars.
- Procedural biome color variation, seeded ground cover and rock scatter, and a translucent sea-level water surface.
- A continuous day/night lighting cycle with changing sun warmth and ambient illumination.
- Placeholder player capsule and first-/third-person camera toggle.
- Bounded 5×5 voxel chunk streaming around the player; deterministic terrain, caves, ore, and tree placement regenerate as the player explores, while sparse edits remain persistent.
- Touch movement/look input, jump and camera controls.
- GL Compatibility renderer selected for mobile.
- Expandable backpack with starter crafting recipes, equipable torches with view-following light, and persistent placeable campfires.
- Live local exploration map with persistent named waypoints, nearest-waypoint compass guidance, fog-of-discovery, proximity-discovered resource markers, and discoverable world landmarks, and a discovery journal that saves landmark locations as navigation waypoints.

## Open the project
1. Install Godot 4.3 or newer on a desktop.
2. Import this folder by selecting project.godot.
3. Run the project with F6/F5.
4. For Android export, install matching Godot export templates and Android build prerequisites.

## Status
This is an evolving engineering foundation, not a finished game or APK. This environment pass is a procedural visual foundation: advanced PBR assets, animated water, weather, detailed vegetation models, and the full precision build editor remain future work. Large worlds require chunk streaming, level-of-detail, and device profiling before high-frequency detail is enabled on mobile.

See docs/ROADMAP.md.


## Weather
Terra includes selectable clear, overcast, and rain conditions. Weather adjusts fog and day/night lighting, with rain particle density scaled to the selected mobile graphics preset. See `docs/WEATHER_TEST_PLAN.md` for manual validation.


Weather selections are saved per world. Existing worlds without a saved weather choice continue with clear skies; new choices are restored when that world is reopened.


## World time
Each world stores its own day/night cycle position. The HUD displays the in-world time, and returning to a saved world resumes its previous lighting phase. Older saves start at the morning default.


## Ambient wildlife
Distant procedural bird flocks add motion to the skyline, follow the player at a large visual distance, animate their wings, and scale in count with Low/Medium/High graphics settings. They rest during night and rain, and are ambient scenery rather than harvestable creatures.


## Night ambience
Procedural emissive fireflies drift and pulse near the player after dark. Their count scales with graphics quality (5/9/14), and they hide during daylight and rain. They are ambient visual effects only and do not add collision or save data.


## Wildflower ground cover
Chunk-seeded low-poly wildflowers add sparse pink-lavender blooms to suitable gentle, moist terrain. Flowers avoid steep slopes, shorelines, and cold/high ground. Low/Medium/High presets use 10/22/34 placement attempts per chunk. Flowers are static MultiMesh scenery without collision or save data.


## Daytime butterflies
Small stylized butterflies flutter around the player during clear or overcast daylight. Their wing animation and count scale with graphics quality (2/4/6); they shelter during rain and are ambient scenery without collision or save data.


## Fern understory
Seeded fern-like plants add layered low-poly greenery to moist, gentle terrain. Each plant uses five simple fronds in a chunk-level MultiMesh batch, with placement attempts scaled by graphics quality (Low 6, Medium 14, High 22 per chunk). They avoid steep slopes, shorelines, and colder/high ground, and have no collision or save data.


## Woodland shrub layer
Chunk-seeded low-poly shrubs add darker leafy clumps and occasional muted berry accents in suitable gentle, moist terrain. Each shrub uses three overlapping crown lobes, batched per chunk; placement attempts scale with graphics quality (Low 4, Medium 7, High 10 per chunk). Shrubs have no collision, harvesting, or save data.

## Tree canopy variation
Harvestable trees now receive stable per-tree variation in trunk proportions, canopy width/height, a secondary foliage lobe, and muted green/bark tones. Variation is seeded from each tree's persistent ID, so chunk reloads preserve its appearance. The mid-distance LOD keeps a single compact crown, and the existing far-distance hide threshold, collision, harvesting, and save IDs are unchanged.


## Woodland floor litter
Seeded, flat low-poly leaf fragments add subtle brown and ochre variation to suitable gentle woodland terrain. Two chunk-level MultiMesh batches avoid per-leaf nodes; placement attempts scale by quality (Low 12, Medium 22, High 34 per chunk). Litter has no collision, interaction, or save data.


## Woodland moss patches
Seeded, flattened low-poly moss cushions add dark and light green accents to moist, gentle woodland ground. Two chunk-level MultiMesh batches keep the detail inexpensive; placement attempts scale by quality (Low 7, Medium 14, High 22 per chunk). Patches avoid steep, cold, dry, shoreline, and river-edge terrain and have no collision or save data.


## Mossy woodland stones
Small deterministic stone clusters with muted moss accents appear in suitable moist, gentle woodland clearings. Each chunk uses two MultiMesh batches, with no collision, harvesting, or save data; they are decorative ground scenery.


## Procedural ambient soundscape
Terra generates a lightweight looping ambience locally at runtime: soft wind and subtle bird/insect tones vary by day/night and clear/overcast/rain weather. Audio is generated in memory with no external sound assets or network dependency, and volume follows the Low/Medium/High quality preset.

Rainy weather can also produce occasional distant, low-volume thunder. Thunder is synthesized locally, occurs at randomized intervals, and does not require external audio assets.


## Weather-aware distance atmosphere
Overcast and rain apply tinted distance fog that gradually softens far terrain. Clear weather eases back to a long, lightly hazed view. Fog density and distance are smoothly blended rather than switched abruptly, and visibility distance scales with Low/Medium/High graphics quality.


## Day/night and weather sky transitions
The procedural sky palette now eases between brighter daytime and darker nighttime colors. Overcast and rain tint the sky and horizon, while the ground-side sky colors transition with the daylight cycle. These are palette transitions on the existing procedural sky, not a cloud-rendering or starfield system.


## Procedural cloud formations
A small, deterministic cloud layer uses a single MultiMesh of low-poly cloud lobes. Formations drift slowly above the player, tint with the day/night cycle and weather, and become fuller during overcast and rain. Cloud counts scale across Low, Medium, and High graphics presets. The system uses no external textures, downloads, or collision bodies.


## Submerged treasure
Each seeded submerged ruin can contain one harvestable ancient-artifact chest. Open it with the pickaxe to collect a persistent artifact; its depletion is saved with the world's existing harvested-object data. Artifact chests are included in nearby resource discovery and use a distinct gold map marker. This is a lightweight first treasure reward, not a full loot table or quest system.


## Underwater relic collection
Submerged ruin chests now yield one of three deterministic relic types: the Tidal Compass, Abyssal Urn, or Stone Tablet. Relics use separate backpack inventory counters and are saved with the existing inventory data. The Discovery Journal includes a collection tracker showing which relic types have been recovered and their quantities; unopened chests remain visible through the existing nearby resource discovery map marker.


## Relic survival bonuses
Recovered relics provide passive underwater benefits: the Tidal Compass adds 5 seconds to the oxygen reserve, the Abyssal Urn increases surface oxygen recovery by 2 seconds per second, and the Stone Tablet strengthens emergency ascent assistance. Completing the three-relic set adds another 10 seconds of oxygen capacity. Benefits derive directly from saved inventory counts, so no extra world-save fields are required.


## Craftable diving equipment
The backpack crafting menu now includes a reinforced diving suit recipe requiring 4 sea glass, 3 copper ore, and 1 pearl. Craft it, then equip or remove it from the equipment controls. While equipped, it adds 10 seconds to maximum underwater oxygen; its crafted and equipped state use the existing saved inventory data.


## Craftable underwater mobility
The backpack crafting menu includes reinforced swim fins requiring 3 sea glass, 2 copper ore, and 1 pearl. Equip or remove them from the equipment controls. Equipped fins increase horizontal underwater swim speed by 50%; the crafted and equipped state is saved with the existing inventory data.


## Abyssal exploration
Deep seabed deposits can contain rare Abyssal Crystals. These deterministic deposits appear only where the seabed is at least 8 meters below the ocean surface and require a pickaxe. The underwater HUD now shows depth and Shelf, Reef, or Abyss zone; the screen tint stays subtle so the underwater view remains readable. Abyssal Crystal counts are shown in the backpack and persist with the existing inventory save.


## Abyssal Rebreather
The backpack crafting menu includes an Abyssal Rebreather requiring 2 Abyssal Crystals, 2 copper ore, and 2 sea glass. Craft it and equip or remove it from the equipment controls. While equipped, it adds 15 seconds to maximum underwater oxygen. Crafted and equipped state use the existing saved inventory data.


## Abyssal Lantern
Craft an Abyssal Lantern in the backpack using 1 Abyssal Crystal, 2 sea glass, and 1 copper ore. Its equipment control toggles a cool cyan OmniLight attached to the camera, giving the player a view-following 18-meter light source for exploring dark underwater areas. The crafted lantern is stored in the existing inventory save; its light turns off when toggled off or when the session ends.


## Dive Status HUD
While underwater, a compact gear line appears beneath the depth readout. It reports equipped diving suit, Abyssal Rebreather, and swim fins, plus whether the Abyssal Lantern is currently switched on. With no active upgrades it reports STANDARD KIT. The line hides at the surface and does not alter oxygen, movement, or equipment behavior.


## Bioluminescent Glow Kelp
Sparse Glow Kelp patches can generate deterministically on seabeds 4 to under 12 meters below sea level, away from river channels. Each patch has a soft teal emissive stalk and fronds and can be harvested with the shovel for 1–2 Glow Kelp. Harvested patches use stable depletion IDs and are tracked by the world's existing harvested-object persistence. Glow Kelp counts appear in the backpack.


## Glow Kelp Flare
Craft two reusable Glow Kelp Flares from 2 Glow Kelp and 1 Sea Glass. Toggle a flare from the backpack to hold a small bioluminescent bulb that casts soft teal light up to 9 meters. The flare stays in inventory when switched off; its active light is session-only and starts off after loading a world. The light uses no real-time battery drain and disables shadows for mobile performance.


## Emergency oxygen capsules
Craft two Oxygen Capsules from 1 Glow Kelp, 2 Sea Glass, and 1 Copper Ore. While underwater, a quick-use HUD control consumes one capsule and restores up to 20 seconds of oxygen, capped at the player's current maximum oxygen capacity. Capsules are stored in the existing persistent backpack inventory; the quick-use control appears only underwater when at least one capsule is available.


## Dive equipment HUD update
The underwater gear strip now also reports an active Glow Kelp Flare, alongside the diving suit, rebreather, swim fins, and Abyssal Lantern. This is a live equipment-state indicator only; it does not alter light behavior or consume additional inventory.


## Depth pressure guidance
The underwater HUD now provides a non-damaging depth advisory: normal pressure in shallow water, a high-pressure gear recommendation from 12 meters, and an extreme-depth warning from 18 meters. These are exploration warnings only; no pressure damage or equipment gate is currently applied. The oxygen capsule button also displays the available capsule count and safely hides when inventory data is unavailable.


## Smart Oxygen Capsule use
The underwater quick-use control disables itself and displays AIR FULL when the diver is already at maximum oxygen. The use handler independently checks the oxygen reserve before consuming a capsule, preventing accidental waste even if invoked outside the normal button state.


## Underwater oxygen alerts
The dive HUD now adds an explicit warning below 15 seconds of remaining oxygen, escalates to a critical ascent warning at 8 seconds, and reports depleted oxygen at zero. Existing emergency-ascent movement behavior is unchanged.


## Underwater oxygen meter
The underwater HUD includes a compact visual oxygen meter beneath the numeric timer. Its fill tracks the current oxygen fraction and changes from cyan to amber and red as oxygen becomes low or critical. The meter is hidden while above water.


## Surface oxygen recovery feedback
When the diver is above water and oxygen is not full, the HUD displays the active refill rate. The displayed rate includes the Tidal Urn relic recovery bonus; the status disappears when the diver submerges and changes to AIR SUPPLY FULL at maximum oxygen.


## Live underwater surface-distance cue
The underwater HUD header now shows the diver's current vertical distance to the water surface, updating with depth to make ascent orientation easier to judge.


## Underwater vertical movement guidance
The dive HUD now reports whether the player is ascending, descending, or holding depth, with vertical speed in meters per second. The indicator is visible only underwater and reads the player's current vertical velocity without changing movement physics.


## Touch dive controls
While underwater, dedicated on-screen ASCEND and DIVE controls let mobile players swim vertically by holding the buttons. Releasing either control returns the diver to neutral buoyancy; the controls hide at the surface and do not change keyboard or emergency-ascent behavior.


## Bluetooth / PlayStation controller support
Terra detects connected Godot-compatible gamepads, including supported DualShock 4 controllers paired through Android Bluetooth settings. The left stick moves, the right stick controls camera look, and configurable buttons handle jump, interact, camera toggle, ascend, and dive. Button assignments are saved locally on the device. Controller input is additive to the existing touchscreen and keyboard controls.


## Controller tuning
The controller settings panel includes configurable stick dead zones, right-stick camera sensitivity, vibration feedback, and PlayStation/Xbox-style profile presets. Settings and button mappings are stored locally on the device. Actual vibration availability depends on the connected controller, Android, and device drivers.


## Controller gameplay shortcuts
Controller button mappings now include quick access to the backpack and crafting, exploration map, landmark journal, and world management. These shortcuts can be reassigned in Controller Settings and are saved alongside movement and action mappings. Standard Godot focus navigation remains available for interactive controls and menus.


## Controller menu navigation
When a Terra menu opens, focus moves to its first available interactive control. Godot's built-in UI focus navigation can then move between focusable controls using a connected controller's directional inputs, with the selected button or option available for confirmation. Touch and mouse interaction remain supported.


## Controller menu confirm and cancel
Terra's menu controls receive automatic focus when opened. The controller's standard confirm input activates the focused UI control through Godot's UI navigation, while the configurable Cancel mapping (default Circle / B) closes the topmost open Terra menu. Gameplay shortcuts are temporarily gated while a menu is open so menu inputs do not also trigger world actions. Touch and mouse remain available.


## Controller-friendly backpack inventory
Backpack inventory entries are focusable controls rather than passive text rows. Controller users can move focus through item stacks, confirm a selection to see its name and quantity in the status area, and scroll the inventory or recipe list with focus-follow behavior. Crafting buttons remain directly focusable and usable through the existing UI navigation.


## Contextual backpack item actions
Oxygen Capsule stacks expose a dedicated USE control beside the selected inventory entry. It is enabled only when the player is underwater, has at least one capsule, and is below maximum oxygen. The action uses the existing validated oxygen restoration path and refreshes the backpack after use; other inventory items remain selection-only unless they have a supported dedicated equipment action.


## State-aware equipment controls
Backpack equipment buttons now show their current on/off or equipped state, disable activation when the matching item is not owned, and display an inventory-aware tooltip. Active equipment can still be switched off even when its owned stack is zero. The survival controller remains responsible for validating every toggle.


## Controller focus visibility
When a menu opens, its focusable controls receive a consistent high-contrast violet focus outline before the first control is focused. Buttons explicitly support keyboard and joypad focus, making the active selection easier to track while navigating inventory, crafting, maps, journals, and other menu windows. Touch and mouse interaction remain available.


## Crafting availability feedback
Crafting recipes now compare their ingredient costs against the current backpack inventory. Unavailable recipes are disabled and show the missing materials with owned/required counts; ready recipes remain directly focusable and craftable by touch, mouse, keyboard, or controller. After a craft attempt, inventory and recipe availability refresh together, with a concise status message. The crafting action still delegates final validation and resource consumption to the survival controller.


## Crafting recipe categories
The backpack crafting panel includes a controller-focusable recipe filter for All, Building, Lighting, Diving, and Other. Recipes are grouped by their existing recipe IDs; filtering only changes row visibility and does not alter recipe costs, outputs, or crafting validation. The default view shows every recipe.


## Backpack inventory filters
The backpack inventory supports All Items, Materials, Tools, Equipment, and Consumables filters. Categories are assigned from existing inventory item IDs and filtering changes only which item rows are shown; it does not modify saved inventory or item quantities. The filter is a standard OptionButton and supports controller focus navigation.


## Backpack item details
Selecting an inventory item displays its current quantity, category, a contextual description, and a relevant usage hint where applicable. Item details are informational; existing equipment controls and item-use validation remain responsible for gameplay actions.


## Backpack inventory sorting
The backpack can sort visible items alphabetically by name, by quantity (highest first), or by category. Sorting works together with the existing category filter and is preserved when equipment or crafting actions refresh the inventory list. It does not change inventory data or stack quantities.


## Per-world backpack storage
Each world now has a separate persistent storage inventory. Select an item in the backpack to store one or all available units, or retrieve one or all units from storage. Transfers reject invalid quantities and equipped-state markers, update the live inventory, and immediately save the active world. Existing world saves migrate by treating a missing storage field as an empty store.


## Controller input hardening
Controller defaults use distinct actions for gameplay, map, journal, inventory, and menu cancel (Cross/A confirm, Circle/B cancel, Square/X interaction, Triangle/Y camera toggle). Both sticks use a radial dead zone with a remapped response curve, right-stick camera look is frame-rate compensated, and legacy local mappings are migrated while preserving customized bindings. While a Terra menu is open, gameplay movement, camera look, and dive actions are suppressed. The controller settings window opens centered and receives initial focus.

The mapping remains configurable because Android gamepad drivers can expose different layouts. Pair the DualShock 4 in Android Bluetooth settings, open Controller Settings, and verify or adjust each action on the actual device.

## Final Android build validation
GitHub Actions now runs a Godot 4.3 headless project import and main-scene startup smoke test for pull requests and main-branch pushes. This validates script/resource loading but does not export an Android APK or replace physical-device testing. See [docs/FINAL_BUILD_TEST_PLAN.md](docs/FINAL_BUILD_TEST_PLAN.md) for the final controller, world, save, performance, and Android acceptance checklist.


## Streamed block-survival world

The block-survival mode now maintains a bounded 5×5 chunk window around the player. As the player crosses chunk boundaries, distant chunks are unloaded and new chunks are generated one per frame. Terrain, caves, ore placement, and tree placement are deterministic from the world seed; sparse block edits are reapplied when a chunk returns. This keeps active world geometry bounded for mobile devices rather than growing memory use without limit.

The automated block-survival smoke test moves the player beyond the original starter area and verifies that the chunk window follows, retains exactly 25 loaded chunks, and regenerates the expected seeded terrain. See `docs/CHUNK_STREAMING_TEST_PLAN.md`.
