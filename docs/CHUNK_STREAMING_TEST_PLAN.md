# Chunk streaming test plan

## Automated checks

Run the Godot validation workflow and confirm the block-survival scene smoke test passes.

The automated test must verify:
- The initial world creates the player, active camera, 25 chunks, and chunk collision.
- The world creates hostile creatures and the survival HUD.
- Moving the player three chunks from the origin shifts the loaded chunk window.
- The active chunk window remains bounded to 25 chunks.
- Chunks behind the player are unloaded.
- Seeded terrain is regenerated in newly streamed chunks.
- Mining, placement, crafting, food, and save serialization continue to work after streaming.

## Manual Android checks

On the Samsung Galaxy A15:
1. Create a new world and walk in one direction across at least six chunk boundaries.
2. Turn around and return to the starting area; confirm the terrain and tree layout are stable.
3. Mine blocks, place blocks, leave the area, and return; confirm edits remain.
4. Repeat while sprinting and record visible frame hitches, memory growth, and thermal behavior.
5. Save, close, and reopen the world; confirm the seed, inventory, player location, and edits persist.

## Acceptance limits

- Keep no more than 25 terrain chunks active.
- Generate at most one newly requested chunk per rendered frame.
- Never overwrite a world save as part of streaming.
- Device performance is not certified by headless CI; complete the manual Android checks before declaring mobile performance validated.
