# Distant thunder ambience test plan

1. Run the project in Godot 4.x with audio enabled.
2. Select RAIN weather and listen for occasional low-volume distant thunder after a randomized delay.
3. Confirm thunder does not occur in CLEAR or OVERCAST weather.
4. Switch away from rain while thunder is playing; confirm no new thunder events are scheduled.
5. Confirm repeated thunder events do not overlap and the existing forest ambience continues.
6. Change Low/Medium/High graphics quality and verify thunder volume follows the selected tier.
7. Listen for clipping, abrupt starts/ends, excessive loudness, and fatigue over an extended session.
8. Verify weather changes and world reloads do not create duplicate thunder players.
9. Profile audio memory, CPU, and playback on the target Android phone.

Thunder is generated as a short mono WAV in memory; it uses no external assets or network access. Godot parsing, playback validation, Android export, and Galaxy A15 testing remain outstanding.
