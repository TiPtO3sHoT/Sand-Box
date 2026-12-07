# Underwater swimming and visibility test plan

## Swimming checks
- Walk into ocean water and confirm the underwater state activates below the waterline.
- Confirm horizontal movement is slower and more damped underwater than on land.
- Confirm vertical descent is softened while submerged.
- Press JUMP while underwater and verify the player receives an upward swim impulse.
- Leave the water and verify normal walking, gravity, and jumping resume.

## Visibility checks
- Confirm a subtle blue-green screen tint and UNDERWATER indicator appear only while submerged.
- Verify the tint strengthens gradually with depth and disappears above the surface.
- Check that the overlay does not block HUD buttons or touch input.

## Mobile checks
- Test joystick and look controls while swimming.
- Compare performance on Low, Medium, and High quality.
- Check water entry/exit at shoreline slopes and chunk boundaries.

## Scope and limitations
- This is a first-pass buoyant swimming controller, not a full dive animation, stamina/breath system, underwater interaction system, or realistic fluid simulation.
- Underwater visibility is a lightweight screen overlay; it does not alter physical camera visibility or fog per object.
- Godot parsing, in-engine gameplay validation, Android export, and Galaxy A15 profiling remain outstanding.
