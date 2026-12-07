# Underwater treasure test plan

## Treasure placement
- Explore deep-ocean areas until a submerged ruin is discovered.
- Confirm the ruin has a small wooden chest with metallic gold bands nearby.
- Revisit the same seeded world and verify chest placement is deterministic.
- Check ruins near chunk boundaries for correct placement and collision.

## Harvesting and rewards
- Try the shovel and confirm the chest rejects the wrong tool.
- Equip the pickaxe and interact with the chest.
- Confirm exactly one ancient artifact is added to the backpack.
- Confirm the chest disappears and its gold resource marker is removed.

## Persistence and discovery
- Save and reload after opening a chest; verify the chest remains depleted and artifact count remains.
- Leave a chest unopened, approach within resource discovery range, and confirm its gold marker appears on the map.
- Confirm the discovery journal continues to list the associated submerged ruin and can save its waypoint.

## Mobile checks
- Verify the chest is visible and targetable with touch controls.
- Compare node count and frame pacing on Low, Medium, and High presets.
- Test underwater oxygen and swim-up controls while approaching and harvesting.

## Scope and limitations
- One deterministic chest is generated per eligible submerged ruin.
- Each chest yields one ancient artifact and requires the pickaxe; this milestone does not add random loot tables, keys, quests, or artifact crafting.
- Godot parsing, runtime gameplay, Android export, and Galaxy A15 performance testing remain outstanding.
