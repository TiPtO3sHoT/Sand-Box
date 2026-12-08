# Block Survival Gameplay

The Android-first entry scene is `scenes/block_survival.tscn`, configured as the project main scene.

## Current playable systems

- Seeded 5x5 chunk terrain with rolling elevation, forest/desert regions, trees, cave pockets, and coal/iron/gold/crystal ore.
- First-person character controller with touch-look, movement joystick, jump, sprint, and keyboard support.
- Exposed-face voxel chunk meshes and chunk-level concave collision.
- Mine/place loop, six visible hotbar slots, extended block cycling, and backpack inventory.
- Crafting: wood to planks, planks to sticks, stone and sticks to a stone pickaxe, coal and sticks to torches, and eight stone into a placeable furnace.
- Place a furnace and aim at it to smelt raw meat into cooked meat, iron ore into iron ingots, or gold ore into gold ingots; each operation consumes one coal.
- Cooked meat restores more hunger and health than raw meat or fruit.
- Gather seeds from grass, prepare grass/dirt into farmland, plant wheat, and let crops grow through saved growth stages.
- Harvest mature wheat for wheat and replacement seeds; craft three wheat into bread for a compact food source.
- Ore mining requires a crafted pickaxe; iron pickaxes last 120 ore strikes, while stone pickaxes last 40.
- Craft iron pickaxes, iron swords, and iron armor from smelted iron ingots. Iron swords deal double melee damage and have 80 durability; equipped iron armor halves incoming hostile damage.
- Tool durability and equipped armor state persist in the world save; broken tools are removed from inventory.
- Cave crawlers pursue quickly and deal light melee damage; defeating them drops fruit.
- Tougher spore brutes have more health, move more slowly, hit harder, and drop collectible spore cores.
- Craft spore cores with crystal ore and a torch into placeable Spore Lanterns that cast a soft green local light.
- Four meadow grazers and two field hares roam seeded habitats; hares are smaller, faster, more skittish, and yield one raw meat while grazers yield two.
- Defeated hostile IDs persist per world, preventing cleared enemies from respawning after reload.
- Seeded meadow grazers and field hares wander through nearby terrain and flee from the player; each species has distinct movement, health, appearance, and meat yield.
- Defeated grazer IDs persist in each world save so hunted wildlife does not respawn after reload.
- Fruit and raw meat restore hunger and health by different amounts.
- Health, hunger, fruit consumption, respawn, day/night lighting, ocean surface, and basic swimming.
- Local save data includes seed, edits, inventory, player position, health, hunger, and day clock.

## Touch controls

- Drag on the left side to move.
- Drag on the right side to look around.
- JUMP and RUN control movement.
- MINE and PLACE interact with the targeted block.
- ATTACK damages a targeted hostile creature.
- CRAFT opens recipes; BAG opens the backpack; EAT consumes fruit.
- BLOCK cycles the selected placeable block; tap a hotbar slot to select one of the first six blocks.

## Validation

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. It verifies player/camera creation, seeded terrain, chunk geometry metadata, collision, controls, hostile creature spawn, crafting, food consumption, hotbar, ocean node, and saved world data.

The Android workflow exports a debug APK and verifies that the project imports and the configured main scene launches. That is not a substitute for installation, thermal/frame-time profiling, and physical touchscreen playtesting on the target Samsung Galaxy A15.

## Deliberate first-pass limits

This is an original voxel-survival foundation, not a reproduction of Minecraft code, art, branding, or proprietary content. The current world is bounded to a 5x5 chunk starting area; it does not yet have infinite streaming, a full liquid simulation, broad animal/ecosystem AI, multiplayer, redstone-like logic, advanced structures, or the complete depth of a commercial survival sandbox.

## Wildlife behavior

Passive meadow grazers use deterministic world-seed spawn points and simple low-cost behavior: they wander within a local area, flee when the player approaches, and can be hunted for two raw-meat items. Their defeated IDs are written into the world save to prevent the same animal from respawning after reload. Raw meat restores more hunger and health than gathered fruit. This is a lightweight first wildlife pass; it is not yet a full ecosystem, breeding, herding, or animal animation system.


## Furnace and smelting

Craft a furnace from eight stone, place it like any other block, then aim at the furnace and tap SMELT. Each smelting action consumes one coal and processes one item. Raw meat becomes cooked meat, iron ore becomes an iron ingot, and gold ore becomes a gold ingot. The EAT action prioritizes cooked meat, then raw meat, then fruit. Furnace inventory and placed-block edits are stored by the existing world save system.


## Farming and bread

Break grass blocks for a chance to gather seeds. Aim at a grass or dirt block and tap FARM to till it into farmland. Aim at prepared farmland and tap FARM again to plant a seed. Wheat takes 60 seconds of active world time to mature. Growth timers are saved and remain active while the crop's chunk is streamed out. Mining a mature crop yields two wheat and one seed; an immature crop returns one seed. Craft three wheat into bread, which restores hunger and health. This first pass does not yet model irrigation, crop stages beyond planted/mature, or farm animals.


## Storage chests

Craft a chest from eight planks, select it in the block cycle, and place it in the world. Aim at the chest and tap CHEST to open its storage panel. STORE ALL transfers backpack items into that chest; TAKE ALL retrieves them. Chest contents are saved by chest coordinate. Mining a chest returns its stored contents to the backpack before dropping the chest item, so breaking a chest does not destroy stored resources.


## Iron equipment and durability

Smelt iron ore into ingots using a furnace and coal. Craft an iron pickaxe from three iron ingots and two sticks, an iron sword from two ingots and one stick, or iron armor from eight ingots. The iron pickaxe is preferred automatically for ore mining and has 120 durability; a stone pickaxe has 40. The iron sword is used automatically in melee, deals two damage per hit, and has 80 durability. Equip or unequip iron armor from the backpack panel; equipped armor reduces hostile damage by 50%. Tool durability and armor state are saved with the world. Tools break at zero durability and are removed from inventory.


## Creature variety

The hostile roster contains four cave crawlers and two spore brutes at seeded starting locations. Crawlers have three health, pursue at higher speed, and deal one damage per hit; they drop fruit. Spore brutes have five health, move more slowly, deal two damage per hit, and drop one spore core. Hostile IDs are saved after defeat so cleared starting enemies do not respawn on reload.

Passive wildlife includes four meadow grazers and two field hares. Hares are smaller, faster to flee, and have two health; they yield one raw meat. Meadow grazers retain three health and yield two raw meat. Older saves that recorded the last two animals as grazer IDs are migrated without respawning those defeated animals.


## Spore Lantern

Defeat spore brutes to collect spore cores. Craft one Spore Lantern from two spore cores, one crystal ore, and one torch. Select it in the block cycle and place it to illuminate nearby caves and builds with a soft green light. The lantern is a normal saved world block; its light is recreated when its chunk loads and removed when the block is mined or its chunk unloads. Lighting uses no dynamic shadows and only creates light nodes for placed lanterns.


## Glass windows and transparent building blocks

Smelt one sand block with one coal in a furnace to produce one Glass block. Select Glass in the block cycle and place it like other building blocks. Glass uses a translucent blue-tinted material so players can build windows, skylights, greenhouses, and viewing panels. Glass is saved as an ordinary world edit and remains in place after reload.


## Wooden doors and gates

Craft a Wooden Door from six planks. Place it in an empty cell with one free cell above; it automatically creates a paired two-block-tall door and consumes one door item. Craft a Wooden Gate from four planks and two sticks; gates occupy one block cell. Aim at either half of a door or at a gate and press OPEN / CLOSE to swing it open or closed. Open states are stored by structure coordinate and persist with the world. Door panels use thin geometry, while gates use a lower, narrower panel so they can serve as fences and yard entrances. Mining either half of a door removes both halves and returns one door item.
