# Geology layers test plan

## Visual checks
- [ ] Explore the same seed twice and confirm cliff/rock color patterns are deterministic.
- [ ] Compare steep slopes with nearby gentle ground; exposed strata should appear mainly on steep faces.
- [ ] Inspect sandstone-like warm bands, neutral rock, and darker mineral-rich variations for clear but natural contrast.
- [ ] Confirm snow/high-altitude coloring remains visible above the geology treatment.
- [ ] Confirm river banks and sandy shorelines retain their existing colors.
- [ ] Paint terrain over a cliff and confirm the player's paint override still takes priority.
- [ ] Sculpt, undo, and redo a slope; geology colors should follow the updated surface shape.

## Performance and device checks
- [ ] Confirm chunk creation/rebuild remains smooth on the Galaxy A15 (SM-A156U).
- [ ] Compare Low, Medium, and High quality presets; geology should not add extra scene nodes or draw calls.
- [ ] Watch for visible color aliasing/banding at normal viewing distance.
- [ ] Verify terrain collision and resource interaction remain unchanged.

## Implementation notes
Geology is currently represented by deterministic vertex colors derived from terrain slope, elevation, and seeded noise. It does not yet create physical rock meshes, layered collision geometry, or texture maps. Godot editor parsing, visual rendering, and Android device performance must be verified in-engine.
