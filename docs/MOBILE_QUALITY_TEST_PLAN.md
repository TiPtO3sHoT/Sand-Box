# Terra mobile quality preset verification

Godot parsing, Android export, and physical-device performance checks have not yet been run.

## Presets
- [ ] Low loads with reduced ground-cover, rock, and tree counts.
- [ ] Low disables the directional sun's real-time shadows.
- [ ] Medium restores balanced scatter density and sun shadows.
- [ ] High restores the current full scatter density.
- [ ] Switching presets while playing rebuilds loaded chunks without duplicates or stale scatter.
- [ ] Close and reopen the app; confirm the selected preset is restored from user settings.
- [ ] Confirm world saves and terrain edits are unchanged by graphics preset changes.

## Samsung Galaxy A15
- [ ] Compare frame pacing, memory, temperature, and battery drain for each preset after 10 minutes.
- [ ] Use Low as the fallback if chunk rebuilds or foliage cause stutter.
- [ ] Confirm UI remains usable in portrait/landscape and the quality menu closes correctly.
