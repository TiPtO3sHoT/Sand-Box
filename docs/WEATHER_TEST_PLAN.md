# Weather system test plan

## Setup
1. Open the Terra project in the configured Godot version.
2. Run the main scene on desktop, then export and run on the target Android phone.
3. Keep the Low, Medium, and High graphics presets available for comparison.

## Checks
- Open WEATHER and select CLEAR. Confirm fog and rain particles are disabled and the normal day/night lighting continues.
- Select OVERCAST. Confirm the sky lighting becomes cooler/dimmer and distance fog is visible.
- Select RAIN. Confirm rain appears around the player, follows movement, and the lighting/fog become cooler and darker.
- Walk and turn while rain is active. Confirm the rain volume follows the player and does not accumulate far away.
- Switch back to CLEAR. Confirm rain stops and fog clears.
- Let the day/night cycle run in each weather mode. Confirm weather lighting remains applied as daylight changes.
- Check all three quality presets. Rain particle counts should scale down on Low and increase on Medium/High.
- Confirm weather selection does not alter terrain, inventory, landmarks, waypoints, or existing world-save data.

## Acceptance
- Weather selection is immediate and reversible.
- Clear remains the default at startup.
- No errors appear in the Godot debugger.
- On the Galaxy A15, rain remains usable without sustained frame-rate collapse or thermal throttling.

## Not yet validated
Godot parsing, visual tuning, frame time, memory use, battery impact, and Android export must be tested in-engine on device.
