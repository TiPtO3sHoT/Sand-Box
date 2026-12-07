# Atmospheric distance fog test plan

1. Run the project in Godot 4.x and observe clear, overcast, and rain weather.
2. Confirm distant terrain gradually softens into the atmosphere rather than ending at a hard visual cutoff.
3. Confirm overcast fog is cool gray-blue and rain fog is darker and denser, with shorter visibility.
4. Switch between weather modes and verify fog density, color, and depth distances blend smoothly without abrupt pops.
5. Confirm clear weather restores long-range visibility.
6. Change Low/Medium/High quality and verify rain particle counts and fog visibility distances update.
7. Check that the sky remains legible and nearby terrain is not obscured excessively.
8. Inspect terrain, water, trees, and landmarks at different elevations and camera angles for fog artifacts.
9. Profile GPU cost, frame time, memory, and thermals on the target Android phone.

Implementation uses standard Environment distance fog, not volumetric fog. Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
