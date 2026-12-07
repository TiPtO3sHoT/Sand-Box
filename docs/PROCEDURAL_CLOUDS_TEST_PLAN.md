# Procedural cloud formations test plan

1. Run the project in Godot 4.x and confirm the cloud layer appears above the player.
2. Confirm formations contain several connected rounded lobes rather than isolated single spheres.
3. Observe movement over several minutes; clouds should drift gently without jittering or abrupt repositioning.
4. Test clear, overcast, and rain: cloud opacity and tint should become fuller and darker as weather worsens.
5. Observe dawn, midday, sunset, and night; cloud tint should transition smoothly with the sky palette.
6. Change Low/Medium/High graphics quality and confirm cloud instance counts change without errors.
7. Travel across terrain and elevation changes; clouds should remain above the player and should not collide with terrain.
8. Check for excessive transparency sorting artifacts, hard silhouettes, or cloud shapes obscuring the player view.
9. Profile GPU, CPU, memory, frame time, thermals, and battery on the target Android phone.

The cloud layer uses one MultiMesh with low-poly sphere lobes, no collision, and no external assets. Godot parsing, in-engine visual validation, Android export, and Galaxy A15 profiling remain outstanding.
