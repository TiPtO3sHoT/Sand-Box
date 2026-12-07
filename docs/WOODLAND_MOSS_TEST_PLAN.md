# Woodland moss patch test plan

1. Import in Godot 4.x and run multiple world seeds.
2. Visit moist, gentle woodland terrain and confirm low-profile dark/light green moss patches appear near the surface.
3. Confirm dry, steep, cold, high, shoreline, and river-edge terrain receives fewer or no patches.
4. Revisit chunks after streaming away and back; placement should remain stable for a given world seed.
5. Check Low/Medium/High presets for 7/14/22 placement attempts per chunk.
6. Confirm patches have no collision and do not interfere with movement, harvesting, terrain editing, water, or map discovery.
7. Profile chunk generation and frame time on the target Android phone.

Source-level implementation only. Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
