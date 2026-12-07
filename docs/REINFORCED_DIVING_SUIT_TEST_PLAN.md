# Reinforced diving suit test plan

- Gather 4 sea glass, 3 copper ore, and 1 pearl.
- Craft one reinforced diving suit from Backpack & Crafting.
- Verify the suit appears in inventory and can be equipped from the equipment controls.
- Enter water and verify maximum oxygen includes the +10-second suit bonus.
- Unequip the suit and verify the bonus is removed; re-equip and verify it returns.
- Save and reload while equipped; verify suit inventory and equipped state persist.
- Attempt crafting with insufficient materials; verify no ingredients are consumed.
- Combine the suit with each relic bonus and the complete relic set; verify maximum oxygen totals stack correctly.

Godot parsing, gameplay runtime, Android export, and Galaxy A15 profiling remain outstanding.


## Reinforced swim fins validation
- [ ] Gather 3 sea glass, 2 copper ore, and 1 pearl; craft one pair of reinforced swim fins.
- [ ] Compare underwater horizontal movement with fins unequipped and equipped; verify the equipped speed target is 4.2 units/second versus the 2.8 baseline.
- [ ] Confirm vertical buoyancy, oxygen consumption, and emergency ascent behavior remain unchanged.
- [ ] Unequip the fins and verify normal underwater speed returns.
- [ ] Save/reload with fins in inventory and equipped; verify both counts persist.
- [ ] Confirm crafting fails cleanly when ingredients are insufficient and does not consume partial costs.
- [ ] Check touch joystick and keyboard movement, including diagonal input, on the Android target.
