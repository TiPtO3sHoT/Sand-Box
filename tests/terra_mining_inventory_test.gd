extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var controller_script := load("res://scripts/survival_controller.gd") as Script
	var controller := controller_script.new() as Node
	root.add_child(controller)

	controller.call("_apply_mining_result", {"ok": true, "resource": "soil", "amount": 2, "message": "Collected soil."}, Vector3.ZERO)
	if int(controller.get("inventory").get("soil", 0)) != 2:
		_fail("Successful shovel result must add soil to the backpack.")
		return

	controller.call("_apply_mining_result", {"ok": true, "resource": "iron_ore", "amount": 1, "message": "Found iron."}, Vector3.ZERO)
	if int(controller.get("inventory").get("iron_ore", 0)) != 1:
		_fail("Successful pickaxe result must add ore to the backpack.")
		return

	controller.call("_apply_mining_result", {"ok": false, "resource": "gold_ore", "amount": 1, "message": "Already excavated."}, Vector3.ZERO)
	if int(controller.get("inventory").get("gold_ore", 0)) != 0:
		_fail("Failed excavation must not award inventory resources.")
		return

	controller.call("_apply_mining_result", {"ok": true, "resource": "stone", "amount": -8, "message": "Invalid yield."}, Vector3.ZERO)
	if int(controller.get("inventory").get("stone", 0)) != 0:
		_fail("Negative resource yields must not reduce or corrupt inventory.")
		return

	controller.queue_free()
	print("TERRA MINING INVENTORY TEST PASSED: successful yields, failed digs, and invalid quantities.")
	quit(0)

func _fail(message: String) -> void:
	push_error("TERRA MINING INVENTORY TEST FAILED: " + message)
	quit(1)
