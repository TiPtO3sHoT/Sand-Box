# Doors and gates validation

## Automated Godot smoke test

Run `tests/block_survival_scene_test.gd` with Godot 4.3 headless. Verify:
- Six planks craft one wooden door.
- Door placement fails without consuming inventory if its upper cell is occupied.
- Successful door placement creates two vertically paired door cells.
- Interacting with either half toggles the shared open state.
- Open panel geometry swings away from the closed doorway.
- The door can be closed again.
- Four planks and two sticks craft one wooden gate.
- Gates can be placed, opened, and closed.
- Door and gate blocks and their open/closed states persist in world saves.
- Mining either door half removes the complete door and returns one door item.

## Manual Android checks

1. Craft a wooden door and gate from the CRAFT panel.
2. Place the door in a two-cell-high opening and the gate in a fence line.
3. Aim at either door half and tap OPEN / CLOSE.
4. Walk through the open doorway, then close it.
5. Open and close the gate from both sides.
6. Save and reload; verify both structures retain their state.
7. Mine the top half of a door and confirm both halves are removed and one door is returned.

## Mobile usability and collision checks

- Verify the OPEN / CLOSE touch target is reachable without obscuring the crosshair.
- Confirm closed doors and gates block player movement and open panels no longer block the doorway.
- Confirm the paired door remains aligned when crossing chunk boundaries.
- Check the thin panels remain visible against bright and dark backgrounds.
