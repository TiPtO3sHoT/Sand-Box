# Ambient birdlife test plan

## Visual behavior
1. Load a world in clear daytime and look toward the skyline; distant bird silhouettes should circle around the player at a high altitude.
2. Move several chunks and confirm the flock remains in the surrounding sky without accumulating extra birds.
3. Watch wing motion and confirm the birds remain distant and do not obstruct normal gameplay.
4. Advance to night; birds should become hidden.
5. Select rain; birds should become hidden. Clear or overcast weather during daytime should show them again.

## Graphics quality
- Low: 3 birds.
- Medium: 5 birds.
- High: 7 birds.
- Change quality while playing and confirm the flock is rebuilt to the selected count.

## Performance and limitations
- No collision, harvesting, AI navigation, audio, or save data is added.
- Confirm no errors if the player or bird nodes are removed during scene reload.
- Godot parsing, visual validation, Android export, and Galaxy A15 performance testing remain required.
