# Underwater depth color test plan

## Visual checks
- Inspect gentle seabeds just offshore for pale, sandy shallow-water coloring.
- Confirm the seabed transitions smoothly through teal and blue-green into darker deep-water tones.
- Check that deeper underwater slopes do not create abrupt color bands.
- Verify exposed rocky terrain above sea level retains geology coloring.
- Verify painted terrain and the existing riverbank tint keep their intended priority.
- Check the gradient beneath ocean water at several camera angles and water transparency settings.

## Mobile checks
- Compare Low, Medium, and High quality; this change adds no geometry, instances, textures, or per-frame work.
- Inspect terrain rebuilds after edits and across streamed chunk boundaries.

## Scope and limitations
- Uses existing terrain vertex colors only; it does not add underwater plants, seabed objects, caustics, visibility attenuation, swimming, or diving.
- Color blending is a visual depth cue, not a physically based underwater rendering system.
- Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
