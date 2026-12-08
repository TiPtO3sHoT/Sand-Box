# Iron equipment validation

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Stone pickaxe crafts from three stone and two sticks and starts with 40 durability.
- Iron pickaxe crafts from three iron ingots and two sticks and starts with 120 durability.
- Iron sword crafts from two iron ingots and one stick and starts with 80 durability.
- Iron armor crafts from eight iron ingots and can be equipped and unequipped.
- Iron sword deals two damage per hit and consumes one durability per attack.
- Equipped iron armor reduces incoming hostile damage by 50%.
- Pickaxe durability decreases when used and the iron pickaxe is preferred over stone.
- Tool durability and equipped armor state serialize into the world save.

## Manual Android checks

1. Smelt iron ore into ingots at a furnace.
2. Craft an iron pickaxe, sword, and armor.
3. Mine ore and check the pickaxe durability counter.
4. Fight a hostile creature with the iron sword and compare hit count against bare hands.
5. Equip armor from the backpack and compare damage received.
6. Save and reopen the world; confirm equipment and durability remain correct.

## First-pass scope

Tools auto-select the best available pickaxe and sword. The first armor tier is a single iron set with flat 50% damage reduction. Individual armor slots, tool repair, enchantments, ranged weapons, and armor visuals remain future work.
