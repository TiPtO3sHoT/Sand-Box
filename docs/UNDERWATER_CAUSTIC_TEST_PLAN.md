# Underwater caustic lighting test plan

## Visual checks
- View shallow seabeds through the ocean surface and confirm soft moving light patches are visible.
- Confirm the shimmer fades as seabed depth increases and is absent above sea level.
- Check that vertex-painted terrain colors remain the base color beneath the effect.
- Inspect chunk edges for visible pattern discontinuities.
- Check water transparency and camera angles for shimmer visibility and excessive brightness.

## Mobile checks
- Compare Low, Medium, and High presets on the target Android device.
- Watch for shader compilation stutter when terrain first appears.
- Confirm no extra meshes, lights, textures, or script-driven per-frame updates are introduced.

## Scope and limitations
- Uses a small procedural fragment-shader pattern on the existing terrain material; it is a stylized caustic cue, not ray-traced or physically accurate light transport.
- The effect is depth-faded and limited to submerged terrain.
- Godot shader compilation, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
