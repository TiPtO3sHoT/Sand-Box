# Furnace and smelting test plan

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Eight stone crafts exactly one furnace.
- One coal and one raw meat produce one cooked meat.
- One coal and one iron ore produce one iron ingot.
- One coal and one gold ore produce one gold ingot.
- Smelting without fuel or input fails without consuming anything.
- Cooked meat restores more hunger and health than raw meat or fruit.
- Furnace inventory, placed blocks, and resulting materials survive save/reload.

## Manual Android checks

On the Galaxy A15:
1. Gather eight stone and craft a furnace.
2. Select the furnace block and place it on level ground.
3. Aim at the furnace and tap SMELT with raw meat and coal in the backpack.
4. Repeat with iron ore and gold ore.
5. Verify each operation consumes exactly one coal and one input item.
6. Save and reopen the world; confirm the furnace block and smelted products remain.
7. Verify the SMELT button remains reachable on the portrait touchscreen layout.

## Known first-pass scope

Smelting is intentionally one item per button press. There is not yet a fuel burn timer, animated furnace fire, queue, progress bar, or automated hopper system.
