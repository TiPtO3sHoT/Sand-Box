# Creature variety validation

## Automated checks

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Six seeded hostiles spawn: four cave crawlers and two spore brutes.
- Crawlers have three health; brutes have five.
- Brutes move more slowly and deal twice the contact damage.
- Defeating a crawler awards fruit; defeating a brute awards one spore core.
- Hostile IDs are stored after defeat and omitted from the next spawn pass.
- Six passive animals spawn: four meadow grazers and two field hares.
- Hares have two health, flee faster, and yield one raw meat.
- Grazers retain three health and yield two raw meat.
- Legacy saves with defeated grazer_4/grazer_5 IDs do not respawn those animals.
- Defeated animal and hostile IDs survive world serialization.

## Manual Android checks

1. Find and fight cave crawlers and spore brutes; compare their movement, health, and contact damage.
2. Confirm spore brutes drop a spore core.
3. Observe meadow grazers and field hares; compare body size and flee response.
4. Hunt one of each species and verify different meat yields.
5. Save and reload; confirm defeated creatures remain cleared.

## First-pass scope

Creatures use lightweight blocky procedural meshes and basic ground pursuit/wander AI. Pathfinding around complex player-built structures, breeding, herds, animation rigs, and biome-specific spawn ecology remain future work.
