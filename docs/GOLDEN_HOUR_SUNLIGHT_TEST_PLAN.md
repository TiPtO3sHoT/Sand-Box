# Golden-hour sunlight test plan

## Visual checks
- Observe the world through a full 12-minute day/night cycle.
- Confirm warm sunlight and a subtle orange horizon tint appear near dawn and dusk.
- Confirm the sunlight returns to a neutral daylight tone around midday.
- Confirm golden-hour warmth does not remain active through the night.
- Repeat in clear, overcast, and rain weather; cloudy weather should retain a more muted warm tint.
- Confirm the existing sky, fog, cloud, and day/night transitions remain smooth.

## Quality checks
- Low: directional shadows remain disabled by the existing quality policy; angular distance is zero.
- Medium: shadow angular distance is 0.35 degrees.
- High: shadow angular distance is 0.55 degrees.
- Compare shadow softness and frame pacing across tiers.

## Validation status
- Source-level changes are committed in this milestone.
- Godot parsing, renderer appearance, Android export, and Galaxy A15 performance have not been verified.
