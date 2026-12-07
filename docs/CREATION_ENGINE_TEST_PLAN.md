# Terra creation engine verification

Run in Godot 4.3+ and on the Android export. Repository changes have not been runtime-tested on a device.

## Terrain editing
- [ ] Aim at terrain and apply raise; confirm a soft hill appears and collision follows the surface.
- [ ] Apply lower; confirm a depression appears and the player remains supported by collision.
- [ ] Apply flatten across uneven terrain; confirm it trends toward the brush-center height.
- [ ] Apply smooth to a sharp edge; confirm it softens the height transition.
- [ ] Paint grass material; confirm the painted patch is visible and remains after leaving/re-entering the chunk.
- [ ] Dig with the survival shovel after using creation tools; confirm the two edit paths coexist.

## Undo and redo
- [ ] Raise terrain, undo, and confirm the prior shape returns.
- [ ] Redo the terrain edit and confirm it returns.
- [ ] Paint a patch, undo, and redo.
- [ ] Place a foundation, undo it, and redo it.
- [ ] Confirm a new edit clears the redo stack.
- [ ] Confirm the history remains bounded and does not grow past 40 transactions.

## Building and persistence
- [ ] Place foundation, wall, and pillar pieces; confirm their collision shapes are present.
- [ ] Save, force-close, and relaunch; confirm terrain edits, paint, and placed pieces restore.
- [ ] Switch to another world and confirm its terrain and placed structures remain isolated.
- [ ] Switch back and confirm the original world restores.
- [ ] Confirm the editor menu remains usable in landscape and touch input does not move the player while tapping controls.

## Galaxy A15 performance
- [ ] Profile chunk rebuild time while editing near a chunk edge.
- [ ] Check memory and frame pacing after placing 100+ pieces.
- [ ] Confirm no sustained frame drops during repeated brush strokes.
