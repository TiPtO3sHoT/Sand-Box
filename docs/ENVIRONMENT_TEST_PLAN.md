# Terra environment milestone verification

Godot editor parsing, Android export, and device runtime checks have not yet been run for this milestone.

## Biomes and terrain
- [ ] Generate multiple seeds and confirm dry, green, rocky, beach, and high-elevation snow color zones appear.
- [ ] Confirm biome boundaries are gradual enough to avoid obvious grid artifacts.
- [ ] Confirm terrain paint still overrides procedural biome colors.
- [ ] Confirm resource and tree placement remains deterministic for a given seed.

## Water
- [ ] Visit low-elevation terrain and confirm the sea-level surface is visible.
- [ ] Confirm water is hidden behind terrain above sea level and does not cover hills.
- [ ] Check water transparency and draw ordering on Android GL Compatibility.
- [ ] Confirm water does not interfere with terrain raycasts or player collision.

## Ground cover and rocks
- [ ] Confirm ground cover appears only on suitable land and not under water or on steep/high terrain.
- [ ] Confirm rock scatter is deterministic and remains within its chunk.
- [ ] Check shadows and visual density at normal play distance.
- [ ] Profile frame time and memory with all nine streamed chunks loaded.

## Day/night
- [ ] Wait through a full 12-minute cycle and confirm daylight, sunset, night, and sunrise.
- [ ] Confirm night visibility remains playable without becoming completely black.
- [ ] Confirm sun shadows and lighting remain stable during chunk streaming.

## Samsung Galaxy A15
- [ ] Profile CPU/GPU, memory, temperature, and battery drain after 10 minutes.
- [ ] Check for transparent water rendering artifacts and frame pacing.
- [ ] If performance is poor, reduce ground-cover instances and disable shadows in the mobile quality preset.
