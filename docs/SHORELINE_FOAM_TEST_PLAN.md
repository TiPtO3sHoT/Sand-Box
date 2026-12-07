# Shoreline foam test plan

## Visual checks
- Visit river sections across multiple chunks and confirm narrow foam ribbons follow both banks without large gaps.
- Visit seeded ponds near chunk boundaries and confirm the foam ring appears continuous as adjacent chunks load.
- Check that foam sits just above the water and does not visibly float far from the shoreline.
- Inspect at low camera angles for z-fighting, excessive brightness, or opaque-looking bands.
- Confirm the existing animated water ripples remain visible beneath and beside the foam.

## Mobile checks
- Compare Low, Medium, and High quality on the target Android phone.
- Watch frame pacing while moving between river and pond chunks.
- Check for first-visibility shader compilation stutter and memory growth during chunk streaming.

## Scope and limitations
- Foam is a lightweight animated ribbon accent, not a fluid simulation.
- This pass covers riverbanks and seeded ponds; ocean beach foam, wave wash, wet sand, and water physics are not included.
- Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
