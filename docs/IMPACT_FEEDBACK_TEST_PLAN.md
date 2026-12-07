# Interaction impact feedback test plan

## Digging and harvesting
- [ ] Shovel impacts produce a brief soil-colored particle burst and a soft, low thud.
- [ ] Harvesting trees produces wood-colored particles and a distinct woody impact.
- [ ] Stone, ore, coal, gold, and crystal deposits produce mineral-colored particles and a harder, brighter impact.
- [ ] Failed interactions do not produce particles or sounds.
- [ ] Effects spawn at the actual hit point, not at the player or camera.
- [ ] Repeated interactions clean up their temporary particle and audio nodes.

## Terrain creation
- [ ] Successful raise/lower/flatten/smooth operations produce a subtle stone/earth impact.
- [ ] Failed or out-of-range creation actions do not produce effects.
- [ ] Undo and redo do not replay impact effects.

## Mobile performance and audio
- [ ] Verify effects and audio on Android with device volume enabled.
- [ ] Check that sound attenuates with distance and does not become excessively loud.
- [ ] Trigger repeated impacts and watch for audio-node or particle-node accumulation.
- [ ] Compare frame pacing on the Galaxy A15 (SM-A156U) under Low, Medium, and High presets.

## Implementation notes
Impact audio is synthesized at runtime as short mono PCM clips; no external sound assets are required. Particle bursts use small one-shot GPU particle systems. Godot parsing, Android audio output, rendering, and device performance have not been verified in-engine.
