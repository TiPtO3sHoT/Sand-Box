# Chest storage validation

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Eight planks craft one chest.
- The chest block can be placed and opened by coordinate.
- STORE ALL transfers backpack counts into the selected chest.
- TAKE ALL restores the same item counts.
- Multiple chest contents remain associated with their own world coordinates.
- Chest contents serialize into the world save and are restored as integer item IDs.
- Mining a chest returns its contents rather than deleting them.

## Manual Android checks

On the Galaxy A15:
1. Gather eight planks and craft a chest.
2. Place it somewhere safe and open it with CHEST.
3. Store several different resources and verify the backpack counts change.
4. Close/reopen the panel and verify the contents remain.
5. Save, close, and reopen the world; check the chest again.
6. Mine the chest and confirm all stored items return to the backpack.

## First-pass scope

The first storage UI supports bulk STORE ALL and TAKE ALL. Individual slot drag/drop, stack limits, multiple chest sizes, labels, and crafting-from-nearby-chests are future work.
