# Terra vegetation LOD verification

Godot parsing, Android export, and runtime behavior have not yet been verified in this environment.

## Tree detail transitions
- [ ] Within 34 m, trees use the detailed trunk and canopy meshes.
- [ ] Beyond 34 m, trees switch to the low-poly distant representation without popping or disappearing.
- [ ] Beyond 92 m, tree meshes are hidden until the player approaches again.
- [ ] Walk back and forth across both thresholds; verify transitions are stable and do not flicker.
- [ ] Tree collision and harvesting work at close range after switching LOD states.
- [ ] Depleted trees remain depleted after chunk unload/reload and world reload.
- [ ] Low, Medium, and High graphics presets still produce their expected tree counts.

## Galaxy A15
- [ ] Compare frame pacing while looking across a dense forest before and after LOD.
- [ ] Check CPU use during movement; LOD updates should remain throttled.
- [ ] Check memory and thermal behavior during a 10-minute walk through several chunks.
- [ ] Confirm tree silhouettes remain acceptable at medium distance and no excessive pop-in occurs.
