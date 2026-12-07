# Dynamic sunlight and cloud-shadow test plan

## Setup
- Open a world with Medium or High graphics quality.
- Use a clear-weather world first, then repeat with overcast and rain.
- Observe a broad terrain area with trees or other objects nearby.

## Visual checks
- Confirm the sun continues its existing smooth day/night rotation and brightness/color transition.
- Confirm tree and terrain shadows remain visible at Medium and High quality.
- Confirm cloud formations cast soft-edged moving shadow shapes onto terrain as the cloud layer drifts.
- Confirm cloud shadows move gradually rather than flickering or snapping.
- Confirm cloud shadows remain subtle and do not make the ground unnaturally dark.
- Confirm overcast/rain lighting remains darker than clear weather and the cloud shadows do not overwhelm it.
- Confirm night lighting remains appropriately dim.

## Performance and quality checks
- Low: directional shadows and cloud shadow casting are disabled.
- Medium: directional shadows and cloud shadow casting are enabled with a 105 m shadow distance.
- High: directional shadows and cloud shadow casting are enabled with a 140 m shadow distance.
- Watch frame pacing, GPU load, heat, and battery use on the target Galaxy A15.
- If transparent cloud meshes do not cast useful shadows on the selected renderer, record that result and revise the cloud-shadow technique rather than increasing shadow cost blindly.

## Validation status
- Source changes are committed in this milestone.
- Godot parsing, renderer-specific shadow behavior, Android export, and device performance have not yet been verified.
