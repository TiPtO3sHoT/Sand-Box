# Mossy woodland stone test plan

1. Run the project in Godot 4.x with several world seeds.
2. Visit moist, gentle woodland clearings and confirm small clusters of muted gray-green stones appear.
3. Confirm steep, cold, high, dry, shoreline, and river-edge areas are filtered out.
4. Stream away and return; clusters should remain stable for the same world seed.
5. Confirm clusters use batched MultiMesh rendering and do not add collision or harvesting behavior.
6. Verify stones do not visibly float, sink, or intersect terrain excessively from different camera angles.
7. Check interactions with trees, shrubs, moss, leaf litter, resource nodes, and terrain editing.
8. Profile chunk generation and frame time on the target Android phone.

Source-level change only. Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
