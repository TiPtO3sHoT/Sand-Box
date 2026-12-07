# Terra final-build acceptance checklist

This checklist is the release gate for the Android test build. A feature is not considered verified merely because its source is present.

## Controller and input
- [ ] Pair a DualShock 4 over Android Bluetooth and confirm it appears in Terra.
- [ ] Verify left-stick movement and right-stick camera look at low and high sensitivity.
- [ ] Verify dead-zone behavior, diagonal movement, and no unwanted drift.
- [ ] Verify Cross/A jump, Square/X interact, Triangle/Y camera, L1/LB ascend, R1/RB dive, Circle/B cancel, and all configurable shortcuts.
- [ ] Verify custom mappings and sensitivity survive app restart; verify old saved mappings migrate without duplicate default actions.
- [ ] Verify D-pad/focus navigation, confirm, cancel, scrolling, and focus visibility in every menu.
- [ ] Verify gameplay movement, camera look, and dive actions remain locked while menus are open.
- [ ] Disconnect/reconnect the controller and verify touch and keyboard remain usable.
- [ ] Verify vibration toggle behavior on the actual controller/device.

## World and survival
- [ ] Verify deterministic world seed regeneration and chunk seams while moving across multiple chunk boundaries.
- [ ] Verify terrain collision, rivers, ponds, ocean, biome transitions, and underwater seabed.
- [ ] Verify harvestable trees/resources, depletion persistence, tool selection, and inventory counters.
- [ ] Verify crafting cost validation, equipment state, storage transfers, and inventory persistence.
- [ ] Verify day/night, weather, wildlife ambience, and mobile graphics presets.
- [ ] Verify diving oxygen, surface recovery, relic bonuses, equipment bonuses, capsules, and underwater navigation.
- [ ] Verify map discovery, waypoints, landmarks, journal, and resource markers.
- [ ] Verify multiple-world create/open/rename/delete and save/reload/backup recovery.
- [ ] Complete remaining creation-editor tools: move, rotate, delete, and precision snapping for placed structures.
- [ ] Replace the placeholder capsule player with a rigged, animated character and complete the remaining high-detail visual asset work.

## Android release
- [ ] Godot headless import and main-scene smoke test pass.
- [ ] Configure and run an Android debug export with the required Godot export templates and Android SDK.
- [ ] Install the APK on the Samsung Galaxy A15 SM-A156U.
- [ ] Test launch, pause/resume, save-on-exit, screen scaling, touch controls, and Bluetooth controls.
- [ ] Profile Low/Medium/High presets for frame rate, memory, heat, and battery during extended play.
- [ ] Confirm no startup/runtime errors, missing resources, or corrupted world saves.
- [ ] Attach the exact tested APK and its version/build information to the release.

## Current limitation
The repository has not yet produced a verified Android APK in this workflow. The new GitHub Actions job performs a Godot 4.3 headless import and main-scene startup smoke test; it is not an Android export or a substitute for Galaxy A15 and DualShock 4 testing.
