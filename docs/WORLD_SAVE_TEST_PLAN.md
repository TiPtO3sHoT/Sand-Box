# Terra world persistence verification

Run this checklist in the Godot 4.3 editor and on the Android export. Automated repository checks do not replace runtime testing of `user://` storage and scene reload behavior.

## World library
- [ ] Fresh install creates one world named "My First World".
- [ ] Create two more worlds with different names; each opens with its own generated seed and empty inventory.
- [ ] Rename a world, close and reopen the app, and confirm the new name remains.
- [ ] Switch between worlds and confirm seed, player location, terrain edits, inventory, and harvested objects remain isolated.
- [ ] Delete a non-active world after confirmation; confirm it disappears from the list.
- [ ] Delete the active world after confirmation; confirm Terra switches to a remaining world.
- [ ] Confirm the final remaining world cannot be deleted.

## Save and restore
- [ ] Dig terrain, harvest a tree, mine a deposit, and collect several resource types.
- [ ] Save manually, force-close the app, relaunch, and verify terrain, backpack, and removed objects persist.
- [ ] Move away from the starting chunk, save, relaunch, and verify the player position restores.
- [ ] Pause the Android app and verify the current world is saved.
- [ ] Make multiple saves, corrupt the primary JSON file, and verify the last-known-good backup loads.
- [ ] Open a pre-v2 `default.json` save and verify the old world seed, position, terrain, and inventory still load.

## Device/performance
- [ ] Test the world library window at the phone's actual landscape resolution and touch scale.
- [ ] Profile save/load latency and memory with a large terrain edit list and harvested-object list.
- [ ] Verify the game remains responsive when switching worlds and that no old-world objects remain after scene reload.
