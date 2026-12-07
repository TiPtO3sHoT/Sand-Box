# Woodland floor litter test plan

1. Import the project in Godot 4.x and run it with several world seeds.
2. Visit gentle, moist woodland terrain and confirm sparse flat brown/ochre leaf fragments appear close to the ground.
3. Confirm steep, cold, high, dry, shoreline, and river-edge terrain receives fewer or no placements.
4. Revisit the same chunks after moving away and returning; placements should remain stable for a given world seed.
5. Switch Low/Medium/High quality presets and confirm placement density scales to 12/22/34 attempts per chunk.
6. Confirm litter has no collision and does not interfere with harvesting, building, terrain editing, map discovery, or water surfaces.
7. Profile chunk generation and frame time on the target Android device; verify the two MultiMesh batches remain inexpensive.

This is a source-level implementation. Godot parsing, visual validation, Android export, and device profiling remain to be completed.
