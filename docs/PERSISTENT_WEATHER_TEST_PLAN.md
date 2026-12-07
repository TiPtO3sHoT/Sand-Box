# Persistent weather test plan

## Migration and defaults
1. Open a world created before schema v7. Confirm it loads normally and starts with Clear weather.
2. Save that world and inspect the saved data: schema version should be 7 and weather should be "clear".
3. Confirm all existing terrain, inventory, resource discoveries, landmarks, and waypoints remain intact.

## Persistence
1. Set World A to Overcast from the WEATHER menu. Confirm the status reports that the choice was saved.
2. Close/reopen the game and verify World A restores Overcast.
3. Set World A to Rain and save. Verify Rain and its particle effect return after reopening.
4. Create or open World B. Confirm it has its own independent weather state (Clear by default).
5. Change World B to Rain, then return to World A. Confirm World A retains its previous selection.

## Failure and regression checks
- Try an unsupported weather string through the controller API; it must be rejected without corrupting the stored choice.
- Confirm selecting weather writes the world save and a failed save is reported.
- Confirm day/night lighting still updates in all weather modes.
- Confirm Low/Medium/High graphics presets still control rain particle counts.
- Confirm legacy save fields remain unchanged.

## Not yet validated
Godot parsing, save migration in-engine, Android export, and Galaxy A15 testing remain required.
