# Underwater oxygen test plan

## Breath and recovery
- Enter the water and confirm the oxygen timer starts counting down from 30 seconds.
- Confirm the low-oxygen warning color appears with 8 seconds or less remaining.
- Reach zero oxygen and verify the one-time emergency ascent assist pushes the player upward.
- Surface and confirm oxygen refills gradually at 6 seconds per real second.
- Dive again before fully replenished and verify the remaining oxygen continues from its recovered value.

## HUD and controls
- Confirm the oxygen readout appears only while underwater and does not intercept touch input.
- Verify normal swim controls and the JUMP swim stroke still work.
- Confirm the emergency warning does not spam the status label every frame.

## Scope and limitations
- This is a simple survival timer, not a health/drowning damage system or equipment-based scuba system.
- Emergency ascent is an assist to help the player reach the surface; it is not a guaranteed safe recovery in every terrain situation.
- Godot parsing, in-engine gameplay validation, Android export, and Galaxy A15 profiling remain outstanding.
