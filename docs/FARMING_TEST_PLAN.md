# Farming and crop persistence test plan

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Grass and dirt can be converted to farmland.
- A seed is consumed when planting a crop above farmland.
- Planted wheat remains in its growing stage before 60 seconds.
- Wheat matures at 60 seconds and changes to the mature crop block.
- Harvesting mature wheat yields two wheat and one seed.
- Harvesting immature wheat returns one seed.
- Three wheat craft one bread, and bread restores hunger.
- Crop growth timers are serialized and restored with the world save.
- Growth timers continue to be retained when a crop's chunk is unloaded.

## Manual Android checks

On the Galaxy A15:
1. Break grass until seeds are collected.
2. Aim at a grass or dirt block and use FARM to prepare soil.
3. Aim at the farmland and use FARM again to plant a seed.
4. Allow the crop to grow, leave the area, and return.
5. Harvest the mature crop and verify wheat and seed drops.
6. Craft bread and eat it.
7. Save and reopen the world; confirm planted crop stages and growth progress persist.

## First-pass scope

Wheat currently has planted and mature states with a 60-second growth timer. Irrigation, multiple visual growth stages, crop-specific light requirements, animal grazing, and automated farming are future work.
