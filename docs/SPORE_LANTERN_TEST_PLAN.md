# Spore Lantern validation

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Two spore cores, one crystal ore, and one torch craft one Spore Lantern.
- The lantern appears in the placeable block cycle and backpack.
- The lantern can be placed into a streamed chunk.
- The chunk creates one local OmniLight3D for each placed lantern.
- The light has no shadows and a seven-unit range.
- The lantern block edit persists in the world save.
- Rebuilding or reloading a chunk recreates the light from its saved block.

## Manual Android checks

1. Defeat spore brutes and collect two spore cores.
2. Gather crystal ore and a torch.
3. Craft and place a Spore Lantern in a cave or sheltered base.
4. Confirm the soft green light illuminates nearby blocks.
5. Mine the lantern and confirm the light disappears.
6. Leave the chunk, return, and verify the lantern and light persist.

## Performance constraints

Lantern positions are collected during the existing chunk voxel scan; lights are created only for placed lanterns. Dynamic shadows remain disabled to protect mobile GPU performance.
