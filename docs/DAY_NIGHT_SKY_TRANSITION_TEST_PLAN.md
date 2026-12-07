# Day/night sky transition test plan

1. Run the project in Godot 4.x and observe the sky through a complete day/night cycle.
2. Confirm the sky top, horizon, and ground-side colors transition gradually rather than changing abruptly.
3. Test clear, overcast, and rain weather at daytime, sunset/dawn, and nighttime.
4. Confirm overcast and rain produce distinct muted sky and horizon palettes.
5. Confirm nighttime remains dark and readable without washing out the terrain horizon.
6. Move the camera across different terrain elevations and inspect the horizon for visible color seams.
7. Switch weather repeatedly and verify the palette eases smoothly while existing fog and lighting remain active.
8. Test Low/Medium/High graphics presets and confirm the sky transition remains functional.
9. Profile frame time, GPU cost, memory, and thermals on the target Android phone.

This change blends colors on the existing ProceduralSkyMaterial. It does not add volumetric clouds, stars, moon geometry, or new terrain rendering. Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
