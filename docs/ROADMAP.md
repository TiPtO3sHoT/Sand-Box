# Terra development roadmap

## Milestone 1 — Android foundation
- [x] Godot project configuration using mobile-friendly GL Compatibility.
- [x] Procedural terrain prototype with collision.
- [x] Placeholder player, camera pivot, and basic mobile HUD.
- [ ] Import and run in Godot; resolve engine-version or device issues.
- [ ] Android export and on-device performance baseline.

## Milestone 2 — World engine
- [x] Stream terrain in chunks around the player.
- [x] Add initial procedural biome color zones and coastal sea-level water surface.
- [x] Add seeded meandering river corridors, carved banks, and subtle eroded ridge detail.
- [x] Add seeded enclosed ponds, carved basins, and chunked shoreline water surfaces.
- [x] Add deterministic ground-cover and rock scatter; existing trees/resources remain seeded.
- [x] Add distance-based tree detail LOD and slope-driven exposed rock strata with seeded mineral variation.
- [x] Seeded procedural terrain is restored from a saved world seed.

## Milestone 3 — Survival interactions
- [x] Short-range resource targeting and harvest interaction.
- [x] Starter axe, shovel, and pickaxe selection; keyboard E and mobile tool control.
- [x] Backpack counters and deterministic terrain resource deposits.
- [x] Initial shovel terrain digging with smooth falloff and chunk edit retention.
- [x] Backpack inventory persists between sessions.
- [x] Harvested trees and resource deposits retain depletion state per world.
- [x] Add lightweight procedural impact particles and synthesized positional sounds for digging, harvesting, and terrain editing.

## Milestone 4 — Creation engine
- [x] Terrain raise, lower, flatten, smooth, and paint operations (initial brush tools).
- [x] Session undo/redo history for terrain, material, and placed-structure edits.
- [x] Place and persist foundation, wall, and pillar building pieces.
- [ ] Efficient local detail with coarser distant geometry.
- [ ] Object move, rotate, delete, and precision snapping tools.

## Milestone 5 — Inventory and persistence
- [x] Organized expandable backpack with live material counts and starter crafting recipes.
- [x] Live local exploration map with terrain, river, water, elevation tint, north-up orientation, and player coordinates.
- [x] Named map waypoints with map markers and per-world persistence.
- [x] Craftable focused flashlight with mobile backpack on/off control.
- [x] Per-world explored-area memory with fog-of-discovery on the local map.
- [x] Nearest-waypoint guidance with distance, compass bearing, and an on-map direction line/edge indicator.
- [x] Proximity-based resource discovery with persistent, type-colored markers on the exploration map; unknown resources remain hidden until approached.
- [x] Add deterministic underwater seabed deposits: sea glass, copper ore, and rare pearls, harvestable with the existing tools and persisted depletion IDs.
- [x] Add seeded submerged stone-ruin landmarks on deep ocean floors, discovered through the existing journal and waypoint system.
- [x] Place one persistent, harvestable ancient-artifact chest at each seeded submerged ruin and show it through nearby resource discovery.
- [x] Add three distinct collectible underwater relic types and a saved collection tracker in the Discovery Journal.
- [x] Give collected relics passive survival effects: extra oxygen capacity, faster surface recovery, and stronger emergency ascent.
- [x] Add a craftable and equippable reinforced diving suit for an additional 10 seconds of oxygen capacity.
- [x] Add craftable reinforced swim fins that increase horizontal underwater swim speed by 50%.
- [x] Add rare, deterministic Abyssal Crystal deposits to seabeds at least 8 meters deep, plus a depth/zone HUD and a lighter underwater tint.
- [x] Add a craftable and equippable Abyssal Rebreather using deep-sea crystals, adding 15 seconds to maximum underwater oxygen.
- [x] Add a craftable Abyssal Lantern with a camera-following cyan light for dark underwater exploration.
- [x] Add an underwater gear-status HUD showing equipped suit, rebreather, fins, and active lantern state.
- [x] Add sparse, deterministic, harvestable bioluminescent Glow Kelp patches to mid-depth seabeds.
- [x] Seeded landmark variety: Ancient Standing Stones, Abandoned Campsites, and Mineral Outcrops, with proximity discovery and persistent map markers.
- [x] Selectable clear, overcast, and rain weather with mobile-scaled rain particles, fog, and weather-aware lighting.
- [x] Persist weather independently in each world save, with older worlds defaulting safely to clear skies.
- [x] Persist the day/night cycle per world and display an in-game world clock; legacy saves default to morning.
- [x] Landmark discovery journal with one-tap waypoint saving for discovered locations.
- [x] Equip crafted torches with a view-following light.
- [x] Place persistent campfires from crafted kits; placement participates in world save and undo/redo.
- [x] Versioned local world saves with last-known-good backups.
- [x] Manual save and save on app pause/close.
- [x] Multiple named worlds with create, open, rename, and delete controls.
- [ ] Cloud backup / cross-device world sync (optional future work).

## Milestone 6 — Visual polish and optimization
- [ ] Lifelike female character model, rig, animation, and customization.
- [x] Lightweight distant bird flocks that follow the player, animate in daylight, and scale with graphics quality.
- [x] Procedural fireflies drift and pulse near the player at night, with mobile quality scaling and rain shelter behavior.
- [x] Seeded low-cost wildflower ground cover appears in suitable gentle, moist terrain and scales with graphics quality.
- [x] Daytime butterflies flutter around the player, with simple wing animation and mobile-scaled counts.
- [x] Procedural looping forest ambience varies with day/night and weather, with mobile quality volume scaling.
- [x] Rain weather includes occasional, locally synthesized distant thunder.
- [x] Weather-aware distance fog smoothly changes visibility and color, with quality-scaled view distance.
- [x] Procedural sky and horizon colors blend with the day/night cycle and weather state.
- [x] Deterministic low-poly cloud formations drift above the player, tint with time and weather, and scale with graphics quality.
- [x] Medium/High quality cloud formations cast moving directional-light shadows; Low quality disables the extra shadow workload.
- [x] Configure the sun shadow distance and bias for the mobile outdoor scene.
- [x] Add a smooth golden-hour sunlight and horizon tint at dawn and dusk, with quality-scaled directional shadow softness.
- [x] Seeded fern-like understory plants add layered greenery in moist, gentle terrain with quality-scaled MultiMesh batches.
- [x] Seeded woodland shrubs add compact leafy clumps and subtle berry accents, scaled for mobile quality tiers.
- [x] Seeded low-profile leaf litter adds subtle woodland floor color variation using chunk-batched MultiMesh rendering.
- [x] Seeded moisture-biased moss patches add subtle green accents to suitable woodland floor terrain.
- [x] Seeded moss-tinted stone clusters add small natural accents to moist woodland clearings.
- [x] Initial foliage/rock scatter, water surface, and day/night lighting cycle.
- [x] Add lightweight shader-driven animated ripples to ocean, river, and pond surfaces; retain mobile-friendly geometry and no water collision.
- [x] Add subtle animated foam ribbons along riverbanks and seeded pond shorelines.
- [x] Trace sea-level terrain contours and add animated foam accents along ocean-facing coastlines.
- [x] Blend damp shoreline sand into dry beach sand and surrounding inland biomes with seeded surface variation.
- [x] Tint submerged terrain by depth, transitioning from pale shallow shelves to darker blue-green seabeds.\n- [x] Add a subtle animated underwater caustic-light pattern to submerged terrain, fading with depth.\n- [x] Add a lightweight underwater screen tint and buoyant swimming movement with a swim-up action.
- [x] Add a timed oxygen reserve, surface recovery, low-oxygen warning, and emergency ascent assist.
- [ ] Advanced PBR materials and detailed vegetation assets.
- [x] Add deterministic tree silhouette and foliage-palette variation while retaining a single-crown mid-distance LOD.

- [ ] Profile CPU, GPU, memory, thermals, and battery on Galaxy A15.
- [x] Add Low/Medium/High mobile foliage-density presets with saved preference and reduced shadows on Low.
- [ ] Tune quality presets and safe mobile defaults on-device.

## Performance rule
Keep high-frequency detail near the player, use chunked geometry and LOD at distance, and profile each quality tier on the target phone before increasing world complexity.


## Underwater treasure validation
- [ ] Visit several submerged ruins in the same seeded world and confirm each has one chest.
- [ ] Confirm the chest requires the pickaxe and awards one ancient artifact.
- [ ] Save, leave, and reload; confirm opened chests stay depleted and artifacts remain in inventory.
- [ ] Confirm unopened chests appear as gold resource markers after entering discovery range.
- [ ] Check chest placement and collision at chunk edges and on uneven seabeds.
- [ ] Profile the added nodes on Low/Medium/High quality on the target phone.


## Underwater relic collection validation
- [ ] Explore multiple submerged ruins and verify chests award the three relic types deterministically for the world seed.
- [ ] Verify each relic has its own backpack counter and the journal tracks each type separately.
- [ ] Collect duplicates and confirm counts increment without overwriting earlier relics.
- [ ] Save and reload; confirm all relic counts and collection progress remain.
- [ ] Confirm opened treasure caches stay depleted and unopened caches retain their map markers.
- [ ] Check journal scrolling and readability on the Android phone screen.


## Relic survival bonuses validation
- [ ] With no relics, verify the oxygen reserve remains 30 seconds and surface recovery is 6 seconds per second.
- [ ] Collect the Tidal Compass; verify maximum oxygen increases by 5 seconds.
- [ ] Collect the Abyssal Urn; verify surface oxygen recovery increases by 2 seconds per second.
- [ ] Collect the Stone Tablet; verify emergency ascent assist uses the stronger upward impulse.
- [ ] Collect all three relic types; verify the full-set bonus adds another 10 seconds of maximum oxygen.
- [ ] Save/reload and confirm relic counts and derived bonuses are restored without a separate save field.
- [ ] Confirm no-relic underwater behavior remains unchanged and inspect the oxygen label on mobile.


## Reinforced diving suit validation
- [ ] Gather 4 sea glass, 3 copper ore, and 1 pearl; craft one reinforced diving suit.
- [ ] Equip the suit and verify maximum oxygen increases by 10 seconds.
- [ ] Unequip the suit and verify maximum oxygen returns to the previous value.
- [ ] Save/reload with the suit in inventory and equipped; verify both counts persist.
- [ ] Confirm crafting fails cleanly when any ingredient is insufficient and does not consume partial costs.
- [ ] Verify relic bonuses continue to stack with the suit bonus.


## Reinforced swim fins validation
- [ ] Gather 3 sea glass, 2 copper ore, and 1 pearl; craft one pair of reinforced swim fins.
- [ ] Compare underwater horizontal movement with fins unequipped and equipped; verify the equipped speed target is 4.2 units/second versus the 2.8 baseline.
- [ ] Confirm vertical buoyancy, oxygen consumption, and emergency ascent behavior remain unchanged.
- [ ] Unequip the fins and verify normal underwater speed returns.
- [ ] Save/reload with fins in inventory and equipped; verify both counts persist.
- [ ] Confirm crafting fails cleanly when ingredients are insufficient and does not consume partial costs.
- [ ] Check touch joystick and keyboard movement, including diagonal input, on the Android target.


## Abyssal exploration validation
- [ ] Explore seabeds shallower than 8 meters and confirm Abyssal Crystals do not spawn there.
- [ ] Explore seabeds at least 8 meters below sea level and confirm rare Abyssal Crystal deposits can appear deterministically for the world seed.
- [ ] Harvest a deposit with the pickaxe and confirm one Abyssal Crystal is added to inventory.
- [ ] Save and reload; confirm Abyssal Crystal counts persist and depleted deposits remain depleted.
- [ ] Verify the underwater HUD reports depth in meters and the Shelf (under 4 m), Reef (4–under 8 m), and Abyss (8 m+) zones.
- [ ] Confirm the revised underwater tint remains readable at shallow and deep depths on Low/Medium/High presets.
- [ ] Profile additional resource nodes and HUD updates on the Galaxy A15.


## Abyssal Rebreather validation
- [ ] Confirm the recipe requires 2 Abyssal Crystals, 2 copper ore, and 2 sea glass.
- [ ] Confirm crafting is rejected without sufficient materials and does not consume partial costs.
- [ ] Equip the rebreather and verify maximum oxygen increases by 15 seconds; remove it and verify the bonus disappears.
- [ ] Save and reload with the rebreather crafted and equipped; confirm both inventory values persist.
- [ ] Verify oxygen HUD maximum and refill behavior remain correct with relic and diving-suit bonuses combined.
- [ ] Check backpack controls and underwater HUD readability on the Galaxy A15.


## Abyssal Lantern validation
- [ ] Gather 1 Abyssal Crystal, 2 sea glass, and 1 copper ore; craft one Abyssal Lantern.
- [ ] Confirm crafting fails cleanly when any ingredient is insufficient and consumes no partial costs.
- [ ] Toggle the lantern on and confirm a cool cyan light follows the camera with an 18-meter range.
- [ ] Toggle it off and confirm the light node is removed; verify it does not consume the crafted lantern.
- [ ] Save/reload and confirm the crafted lantern remains in inventory while the light starts switched off.
- [ ] Inspect light readability, performance, and backpack button sizing on Low/Medium/High and the Galaxy A15.


## Dive Status HUD validation
- [ ] Submerge with no equipment and confirm the status line reads STANDARD KIT.
- [ ] Equip each diving upgrade individually and confirm its label appears while underwater.
- [ ] Switch the Abyssal Lantern on and off underwater; confirm LANTERN appears and disappears without consuming the item.
- [ ] Return to the surface and confirm the gear line hides with the other underwater HUD elements.
- [ ] Confirm the HUD does not change oxygen capacity, recovery, swimming speed, or equipment persistence.
- [ ] Check text fit and readability on narrow Android screens, including the Galaxy A15.


## Glow Kelp validation
- [ ] Explore seabeds 4 to under 12 meters deep and confirm sparse Glow Kelp patches can appear.
- [ ] Confirm Glow Kelp does not spawn outside its depth band or in river channels.
- [ ] Harvest a patch with the shovel and confirm 1–2 Glow Kelp are added to the backpack.
- [ ] Confirm the emissive fronds remain visible in underwater lighting without excessive brightness.
- [ ] Save, reload, and revisit the patch location; confirm harvested Glow Kelp does not respawn.
- [ ] Check visual readability and performance on the Galaxy A15.


## Glow Kelp Flare validation
- [ ] Gather 2 Glow Kelp and 1 Sea Glass; craft two Glow Kelp Flares.
- [ ] Confirm crafting fails without sufficient ingredients and does not consume partial costs.
- [ ] Toggle the flare on and confirm the teal bulb follows the camera and lights nearby underwater terrain within 9 meters.
- [ ] Toggle it off and confirm the light node is removed without consuming the flare.
- [ ] Save/reload and confirm crafted flare counts persist while the active light starts off.
- [ ] Check visual brightness, backpack control sizing, and performance on the Galaxy A15.


## Emergency oxygen capsule validation
- [ ] Gather 1 Glow Kelp, 2 Sea Glass, and 1 Copper Ore; craft two Oxygen Capsules.
- [ ] Confirm insufficient ingredients do not consume partial crafting costs.
- [ ] Submerge with a capsule and verify the quick-use control appears; surface and verify it hides.
- [ ] Use a capsule underwater and verify up to 20 seconds are restored, capped at maximum oxygen.
- [ ] Confirm one capsule is consumed per use and the backpack count updates immediately.
- [ ] Save/reload and verify remaining capsule inventory persists.
- [ ] Check quick-use control placement and readability on the Galaxy A15.


## Dive equipment HUD validation
- [ ] Equip each underwater item separately and confirm the dive strip reports the correct active equipment.
- [ ] Toggle the Abyssal Lantern and Glow Kelp Flare independently and confirm both labels update immediately.
- [ ] Turn both lights off and confirm their labels disappear while passive equipment labels remain.
- [ ] Surface and confirm the dive strip hides; submerge and confirm it reflects current equipment state.
- [ ] Check label fit and readability on narrow Android screens.


## Depth pressure HUD validation
- [ ] Confirm pressure reads NORMAL below 12 meters.
- [ ] Confirm the high-pressure advisory appears at 12 meters and clears when shallower.
- [ ] Confirm the extreme-depth warning appears at 18 meters.
- [ ] Confirm warnings do not apply damage or block movement.
- [ ] Confirm the oxygen capsule button shows the remaining count and hides with zero capsules.
- [ ] Verify HUD remains stable when inventory is unavailable during initialization.


## Oxygen Capsule use validation
- [ ] With full oxygen, confirm the capsule button is disabled and displays AIR FULL.
- [ ] Attempt use at full oxygen and confirm no capsule is consumed.
- [ ] Use a capsule below maximum oxygen and confirm one capsule is consumed and up to 20 seconds are restored.
- [ ] Confirm oxygen never exceeds equipment-adjusted maximum capacity.
- [ ] Confirm the button updates immediately after using the last capsule.


## Oxygen warning HUD validation
- [ ] Above 15 seconds, confirm no oxygen warning is shown.
- [ ] At 15 seconds or less, confirm LOW OXYGEN warning appears.
- [ ] At 8 seconds or less, confirm warning escalates to CRITICAL OXYGEN.
- [ ] At zero oxygen, confirm OXYGEN DEPLETED warning appears and existing emergency ascent assist remains active.
- [ ] Surface and confirm the warning hides; dive again and confirm warning state follows the remaining oxygen.
- [ ] Check warning and gear rows do not overlap on narrow Android displays.


## Oxygen meter validation
- [ ] Confirm the oxygen meter appears only while underwater.
- [ ] Confirm the fill decreases proportionally as oxygen drains and increases while surfaced.
- [ ] Confirm the meter changes from cyan to amber at 15 seconds and red at 8 seconds.
- [ ] Confirm equipment bonuses correctly change the meter's full capacity.
- [ ] Check the meter, capsule button, depth and warning labels on narrow Android screens.


## Surface oxygen recovery feedback validation
- [ ] Surface with partially depleted oxygen and confirm the refill rate is displayed.
- [ ] Equip the Tidal Urn relic and confirm the displayed rate includes its recovery bonus.
- [ ] Confirm the refill status hides underwater and AIR SUPPLY FULL appears at maximum oxygen.
- [ ] Confirm oxygen continues to recover at the displayed rate and respects equipment-adjusted maximum capacity.


## Surface-distance cue validation
- [ ] Dive below the water and confirm the HUD shows the current distance to the surface.
- [ ] Swim upward and confirm the displayed distance decreases smoothly.
- [ ] Descend and confirm the displayed distance increases.
- [ ] Surface and confirm the underwater cue hides.
- [ ] Check the text remains readable and fits on narrow Android screens.


## Vertical movement guidance validation
- [ ] Swim upward and confirm ASCENDING with a positive vertical speed.
- [ ] Allow the diver to sink and confirm DESCENDING with a positive downward speed.
- [ ] Stabilize vertical movement and confirm HOLDING DEPTH.
- [ ] Confirm the indicator hides above the water.
- [ ] Check the added row does not overlap the oxygen warning or gear status on narrow screens.

- [x] Add iron pickaxe, sword, and armor crafting; tool durability; doubled melee damage; and 50% armor mitigation with save persistence.

- [x] Add distinct cave crawler and spore brute enemies with different health, speed, damage, drops, and saved defeat IDs.
- [x] Add field hares alongside meadow grazers with distinct models, flee behavior, health, harvest yields, and backward-compatible save IDs.

- [x] Turn spore brute loot into a craftable, placeable Spore Lantern with chunk-managed local lighting and persistent block placement.

- [x] Add smelted translucent glass blocks for windows, skylights, and greenhouse walls, including save persistence and mobile-friendly material settings.

- [x] Add paired, swing-open wooden doors and lower wooden gates with crafting, mobile interaction, and persistent open/closed state.
