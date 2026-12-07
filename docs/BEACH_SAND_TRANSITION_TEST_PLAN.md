# Beach sand transition test plan

## Visual checks
- Inspect gentle ocean beaches for a gradual damp-to-dry sand transition.
- Confirm the upper beach blends into the surrounding biome instead of ending as a hard color stripe.
- Check different seeds and coast orientations for natural variation without obvious repeated patterns.
- Verify steep coastal cliffs retain their exposed geology colors.
- Verify painted terrain and riverbank coloring retain their existing priority.
- Check shoreline foam and ocean water remain visually unchanged.

## Mobile checks
- Compare Low, Medium, and High quality; this change adds no meshes, instances, or per-frame work.
- Inspect chunk boundaries for color continuity and check edited terrain rebuilds.

## Scope and limitations
- This is vertex-color blending on the existing terrain mesh, not a physical sand layer or texture-map material.
- Only gentle terrain receives the beach transition; steep slopes retain geology shading.
- Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
