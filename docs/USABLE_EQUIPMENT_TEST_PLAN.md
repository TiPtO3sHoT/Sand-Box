# Usable equipment and campfire test plan

## Torch equipment
1. Gather enough wood and coal to craft torches.
2. Open BAG / CRAFT and craft a torch batch.
3. Choose EQUIP / PUT AWAY TORCH.
4. Confirm one torch is consumed, a held torch appears in first-person view, and nearby terrain is illuminated.
5. Put the torch away and confirm the remaining torch count is unchanged.

## Campfire placement
1. Gather enough wood and stone to craft a campfire kit.
2. Craft one campfire kit in BAG / CRAFT.
3. Aim at natural terrain within range and choose PLACE CAMPFIRE.
4. Confirm the kit is consumed only after successful placement.
5. Confirm the campfire has visible logs/flame, a warm local light, and a collision footprint.
6. Aim at a resource/build object or empty sky and confirm placement is rejected without consuming a kit.

## Persistence and edit history
1. Save the world after placing a campfire, close/reopen the world, and confirm the campfire remains.
2. Confirm campfire placement can be undone and redone during the current session.
3. Confirm older saved worlds containing only foundation, wall, or pillar objects still load.

## Android performance
- Test torch and campfire lighting on Low, Medium, and High presets.
- Confirm both lights have shadows disabled and remain responsive on the Galaxy A15.
- Check for excessive brightness, clipping, or obstruction from the held torch model.

## Verification limitation
Godot is not installed in the implementation environment. Script parsing, in-engine rendering, Android export, and Galaxy A15 performance remain unverified until the project is run in Godot.
