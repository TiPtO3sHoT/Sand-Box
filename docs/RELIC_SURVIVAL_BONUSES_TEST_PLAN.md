# Relic survival bonuses test plan

## Baseline
- Start a world with no relics and enter the water.
- Confirm the oxygen reserve is 30 seconds and surface recovery is 6 seconds per second.
- Allow oxygen to deplete and confirm the existing emergency ascent behavior remains.

## Individual relic effects
- Collect a Tidal Compass and verify maximum oxygen becomes 35 seconds.
- Collect an Abyssal Urn and verify surface recovery becomes 8 seconds per second.
- Collect a Stone Tablet and verify emergency ascent uses a stronger upward assist.
- Confirm each effect appears immediately after collecting the relic, without reopening the world.

## Full collection
- Collect at least one of each relic.
- Verify maximum oxygen becomes 45 seconds (30 base + 5 compass + 10 full-set bonus).
- Verify the urn recovery and tablet ascent benefits remain active together.

## Persistence and regression
- Save and reload; verify relic inventory and all derived effects are restored.
- Confirm worlds with no relics retain the original oxygen values.
- Verify the oxygen HUD displays current and maximum reserve and remains readable on the target phone.

## Scope and limitations
- Relic effects are passive and derived from saved inventory counts; no additional save schema fields are introduced.
- Benefits apply per world through that world's existing backpack inventory.
- Godot parsing, runtime validation, Android export, and Galaxy A15 profiling remain outstanding.
