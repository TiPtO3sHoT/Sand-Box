extends CanvasLayer

var player: CharacterBody3D
var survival: Node
var main_node: Node
var joystick_value := Vector2.ZERO
var joystick_origin := Vector2.ZERO
var look_delta := Vector2.ZERO
var joystick_touch := -1
var look_touch := -1
var look_sensitivity := 0.004
var inventory_label: Label
var status_label: Label
var title_label: Label
var world_time_label: Label
var time_refresh_elapsed := 0.0
var underwater_overlay: ColorRect
var underwater_label: Label
var is_underwater := false
var oxygen_remaining := 30.0
var oxygen_depleted_announced := false
var oxygen_label: Label
var surface_recovery_label: Label
var oxygen_meter: ProgressBar
var oxygen_warning_label: Label
var oxygen_capsule_button: Button
var depth_label: Label
var pressure_label: Label
var ascent_status_label: Label
var dive_gear_label: Label
var dive_vertical_input := 0.0
var ascend_button: Button
var descend_button: Button
var controller_id := -1
var controller_status_label: Label
var controller_button_map := {"jump": 0, "interact": 2, "camera": 3, "ascend": 4, "dive": 5, "inventory": 8, "map": 17, "journal": 11, "worlds": 9, "cancel": 1}
var controller_previous_buttons := {}
var controller_config_path := "user://terra_controller.cfg"
var controller_button_names := ["Cross / A", "Circle / B", "Square / X", "Triangle / Y", "L1 / LB", "R1 / RB", "L2 / LT", "R2 / RT", "Share / Back", "Options / Start", "L3", "R3", "D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right", "PS / Guide", "Touchpad"]
var controller_deadzone := 0.18
var controller_look_sensitivity := 7.0
var controller_vibration_enabled := true
var selected_inventory_item := ""
var action_button: Button
var camera_button: Button
var nearby_ship_station_id := ""
var nearby_orbital_service_id := ""
var nearby_airlock_prompt := ""
var eva_oxygen_label: Label
var eva_oxygen_meter: ProgressBar
const BASE_MAX_OXYGEN_SECONDS := 30.0
const BASE_OXYGEN_RECOVERY_PER_SECOND := 6.0
const WATER_SURFACE_LEVEL := -2.0

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	underwater_overlay = ColorRect.new()
	underwater_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	underwater_overlay.color = Color(0.035, 0.22, 0.34, 0.12)
	underwater_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	underwater_overlay.visible = false
	root.add_child(underwater_overlay)
	underwater_label = Label.new()
	underwater_label.text = "UNDERWATER  •  SWIM UP"
	underwater_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	underwater_label.position = Vector2(-100, 82)
	underwater_label.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
	underwater_label.add_theme_font_size_override("font_size", 20)
	underwater_label.visible = false
	underwater_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(underwater_label)
	surface_recovery_label = Label.new()
	surface_recovery_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	surface_recovery_label.position = Vector2(-150, 82)
	surface_recovery_label.add_theme_font_size_override("font_size", 16)
	surface_recovery_label.add_theme_color_override("font_color", Color(0.48, 0.92, 0.78))
	surface_recovery_label.visible = false
	surface_recovery_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(surface_recovery_label)
	oxygen_label = Label.new()
	oxygen_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oxygen_label.position = Vector2(-82, 110)
	oxygen_label.add_theme_font_size_override("font_size", 17)
	oxygen_label.add_theme_color_override("font_color", Color(0.72, 0.94, 1.0))
	oxygen_label.visible = false
	oxygen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(oxygen_label)
	oxygen_meter = ProgressBar.new()
	oxygen_meter.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oxygen_meter.position = Vector2(-110, 132)
	oxygen_meter.custom_minimum_size = Vector2(180, 10)
	oxygen_meter.min_value = 0.0
	oxygen_meter.max_value = 1.0
	oxygen_meter.value = 1.0
	oxygen_meter.show_percentage = false
	oxygen_meter.visible = false
	oxygen_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var oxygen_track := StyleBoxFlat.new()
	oxygen_track.bg_color = Color(0.04, 0.10, 0.14, 0.85)
	oxygen_track.corner_radius_top_left = 5
	oxygen_track.corner_radius_top_right = 5
	oxygen_track.corner_radius_bottom_left = 5
	oxygen_track.corner_radius_bottom_right = 5
	oxygen_meter.add_theme_stylebox_override("background", oxygen_track)
	var oxygen_fill := StyleBoxFlat.new()
	oxygen_fill.bg_color = Color(0.22, 0.82, 0.94, 1.0)
	oxygen_fill.corner_radius_top_left = 5
	oxygen_fill.corner_radius_top_right = 5
	oxygen_fill.corner_radius_bottom_left = 5
	oxygen_fill.corner_radius_bottom_right = 5
	oxygen_meter.add_theme_stylebox_override("fill", oxygen_fill)
	root.add_child(oxygen_meter)
	eva_oxygen_label = Label.new()
	eva_oxygen_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	eva_oxygen_label.position = Vector2(-112, 218)
	eva_oxygen_label.add_theme_font_size_override("font_size", 16)
	eva_oxygen_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	eva_oxygen_label.visible = false
	eva_oxygen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(eva_oxygen_label)
	eva_oxygen_meter = ProgressBar.new()
	eva_oxygen_meter.set_anchors_preset(Control.PRESET_CENTER_TOP)
	eva_oxygen_meter.position = Vector2(-110, 242)
	eva_oxygen_meter.custom_minimum_size = Vector2(180, 10)
	eva_oxygen_meter.min_value = 0.0
	eva_oxygen_meter.max_value = 100.0
	eva_oxygen_meter.show_percentage = false
	eva_oxygen_meter.visible = false
	eva_oxygen_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(eva_oxygen_meter)
	oxygen_warning_label = Label.new()
	oxygen_warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oxygen_warning_label.position = Vector2(-125, 194)
	oxygen_warning_label.add_theme_font_size_override("font_size", 15)
	oxygen_warning_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.30))
	oxygen_warning_label.visible = false
	oxygen_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(oxygen_warning_label)
	oxygen_capsule_button = Button.new()
	oxygen_capsule_button.text = "USE OXYGEN CAPSULE"
	oxygen_capsule_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
	oxygen_capsule_button.position = Vector2(86, 104)
	oxygen_capsule_button.custom_minimum_size = Vector2(164, 38)
	oxygen_capsule_button.visible = false
	oxygen_capsule_button.pressed.connect(_use_oxygen_capsule)
	root.add_child(oxygen_capsule_button)
	depth_label = Label.new()
	depth_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	depth_label.position = Vector2(-110, 150)
	depth_label.add_theme_font_size_override("font_size", 16)
	depth_label.add_theme_color_override("font_color", Color(0.72, 0.82, 1.0))
	depth_label.visible = false
	depth_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(depth_label)
	pressure_label = Label.new()
	pressure_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pressure_label.position = Vector2(-110, 172)
	pressure_label.add_theme_font_size_override("font_size", 14)
	pressure_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42))
	pressure_label.visible = false
	pressure_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pressure_label)
	ascent_status_label = Label.new()
	ascent_status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ascent_status_label.position = Vector2(-110, 194)
	ascent_status_label.add_theme_font_size_override("font_size", 14)
	ascent_status_label.add_theme_color_override("font_color", Color(0.48, 0.92, 0.78))
	ascent_status_label.visible = false
	ascent_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ascent_status_label)
	dive_gear_label = Label.new()
	dive_gear_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	dive_gear_label.position = Vector2(-170, 238)
	dive_gear_label.add_theme_font_size_override("font_size", 12)
	dive_gear_label.add_theme_color_override("font_color", Color(0.68, 0.94, 0.90))
	dive_gear_label.visible = false
	dive_gear_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dive_gear_label)
	var stick := Panel.new()
	stick.custom_minimum_size = Vector2(150, 150)
	stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick.position = Vector2(34, -184)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.10, 0.34)
	style.corner_radius_top_left = 75
	style.corner_radius_top_right = 75
	style.corner_radius_bottom_left = 75
	style.corner_radius_bottom_right = 75
	stick.add_theme_stylebox_override("panel", style)
	root.add_child(stick)
	title_label = Label.new()
	title_label.text = "TERRA  •  " + String(main_node.get("world_name")).to_upper()
	title_label.position = Vector2(18, 14)
	root.add_child(title_label)
	world_time_label = Label.new()
	world_time_label.position = Vector2(18, 66)
	world_time_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66))
	root.add_child(world_time_label)
	_update_world_time_label()
	inventory_label = Label.new()
	inventory_label.position = Vector2(18, 42)
	inventory_label.custom_minimum_size = Vector2(230, 126)
	inventory_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.88))
	root.add_child(inventory_label)
	status_label = Label.new()
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_label.position = Vector2(28, -218)
	status_label.custom_minimum_size = Vector2(300, 32)
	root.add_child(status_label)
	var quality_button := Button.new()
	quality_button.text = "QUALITY"
	quality_button.custom_minimum_size = Vector2(100, 42)
	quality_button.position = Vector2(370, 158)
	quality_button.pressed.connect(_open_quality_menu)
	root.add_child(quality_button)
	var weather_button := Button.new()
	weather_button.text = "WEATHER"
	weather_button.custom_minimum_size = Vector2(104, 42)
	weather_button.position = Vector2(18, 208)
	weather_button.pressed.connect(_open_weather_menu)
	root.add_child(weather_button)
	var save_button := Button.new()
	save_button.text = "SAVE WORLD"
	save_button.custom_minimum_size = Vector2(124, 42)
	save_button.position = Vector2(18, 158)
	save_button.pressed.connect(_save_world)
	root.add_child(save_button)
	var edit_button := Button.new()
	edit_button.text = "CREATE"
	edit_button.custom_minimum_size = Vector2(100, 42)
	edit_button.position = Vector2(260, 158)
	edit_button.pressed.connect(_open_creation_menu)
	root.add_child(edit_button)
	var bag_button := Button.new()
	bag_button.text = "BAG / CRAFT"
	bag_button.custom_minimum_size = Vector2(112, 42)
	bag_button.position = Vector2(480, 158)
	bag_button.pressed.connect(_open_backpack_menu)
	root.add_child(bag_button)
	var map_button := Button.new()
	map_button.text = "MAP"
	map_button.custom_minimum_size = Vector2(82, 42)
	map_button.position = Vector2(600, 158)
	map_button.pressed.connect(_open_exploration_map)
	root.add_child(map_button)
	var controller_button := Button.new()
	controller_button.text = "CONTROLLER"
	controller_button.custom_minimum_size = Vector2(126, 42)
	controller_button.position = Vector2(18, 258)
	controller_button.pressed.connect(_open_controller_settings)
	root.add_child(controller_button)
	controller_status_label = Label.new()
	controller_status_label.position = Vector2(18, 306)
	controller_status_label.add_theme_font_size_override("font_size", 13)
	controller_status_label.add_theme_color_override("font_color", Color(0.68, 0.92, 0.86))
	root.add_child(controller_status_label)
	_load_controller_config()
	var journal_button := Button.new()
	journal_button.text = "JOURNAL"
	journal_button.custom_minimum_size = Vector2(104, 42)
	journal_button.position = Vector2(700, 158)
	journal_button.pressed.connect(_open_landmark_journal)
	root.add_child(journal_button)
	var worlds_button := Button.new()
	worlds_button.text = "WORLDS"
	worlds_button.custom_minimum_size = Vector2(100, 42)
	worlds_button.position = Vector2(150, 158)
	worlds_button.pressed.connect(_open_world_menu)
	root.add_child(worlds_button)
	var ship_button := Button.new()
	ship_button.text = "SHIP"
	ship_button.custom_minimum_size = Vector2(92, 42)
	ship_button.position = Vector2(820, 158)
	ship_button.pressed.connect(_open_ship_command_menu)
	root.add_child(ship_button)
	var pickaxe := Button.new()
	pickaxe.text = "PICK"
	pickaxe.custom_minimum_size = Vector2(76, 44)
	pickaxe.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pickaxe.position = Vector2(-258, 14)
	pickaxe.pressed.connect(_select_tool.bind("pickaxe"))
	root.add_child(pickaxe)
	var axe := Button.new()
	axe.text = "AXE"
	axe.custom_minimum_size = Vector2(76, 44)
	axe.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	axe.position = Vector2(-174, 14)
	axe.pressed.connect(_select_tool.bind("axe"))
	root.add_child(axe)
	var shovel := Button.new()
	shovel.text = "SHOVEL"
	shovel.custom_minimum_size = Vector2(86, 44)
	shovel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	shovel.position = Vector2(-88, 14)
	shovel.pressed.connect(_select_tool.bind("shovel"))
	root.add_child(shovel)
	action_button = Button.new()
	action_button.text = "USE TOOL"
	action_button.custom_minimum_size = Vector2(112, 58)
	action_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_button.position = Vector2(-134, -250)
	action_button.pressed.connect(_interact)
	root.add_child(action_button)
	var jump := Button.new()
	jump.text = "JUMP"
	jump.custom_minimum_size = Vector2(92, 58)
	jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump.position = Vector2(-126, -104)
	jump.pressed.connect(_jump)
	root.add_child(jump)
	ascend_button = Button.new()
	ascend_button.text = "ASCEND ↑"
	ascend_button.custom_minimum_size = Vector2(104, 52)
	ascend_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ascend_button.position = Vector2(-238, -174)
	ascend_button.visible = false
	ascend_button.button_down.connect(_set_dive_vertical_input.bind(1.0))
	ascend_button.button_up.connect(_set_dive_vertical_input.bind(0.0))
	root.add_child(ascend_button)
	descend_button = Button.new()
	descend_button.text = "DIVE ↓"
	descend_button.custom_minimum_size = Vector2(104, 52)
	descend_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	descend_button.position = Vector2(-238, -104)
	descend_button.visible = false
	descend_button.button_down.connect(_set_dive_vertical_input.bind(-1.0))
	descend_button.button_up.connect(_set_dive_vertical_input.bind(0.0))
	root.add_child(descend_button)
	camera_button = Button.new()
	camera_button.text = "3RD"
	camera_button.custom_minimum_size = Vector2(76, 48)
	camera_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	camera_button.position = Vector2(-116, -174)
	camera_button.pressed.connect(_toggle_camera)
	root.add_child(camera_button)
	if survival != null:
		survival.connect("inventory_changed", _on_inventory_changed)
		_on_inventory_changed(survival.get("inventory"), "Ready. Explore, gather, and shape your world.")

func _get_relic_count(relic_id: String) -> int:
	if not is_instance_valid(survival):
		return 0
	var items: Dictionary = survival.get("inventory")
	return int(items.get(relic_id, 0))

func _get_max_oxygen_seconds() -> float:
	var bonus := 5.0 if _get_relic_count("relic_compass") > 0 else 0.0
	var full_set := _get_relic_count("relic_compass") > 0 and _get_relic_count("relic_urn") > 0 and _get_relic_count("relic_tablet") > 0
	var suit_bonus := 10.0 if _get_relic_count("diving_suit_equipped") > 0 else 0.0
	var rebreather_bonus := 15.0 if _get_relic_count("abyssal_rebreather_equipped") > 0 else 0.0
	return BASE_MAX_OXYGEN_SECONDS + bonus + (10.0 if full_set else 0.0) + suit_bonus + rebreather_bonus

func _get_oxygen_recovery_rate() -> float:
	return BASE_OXYGEN_RECOVERY_PER_SECOND + (2.0 if _get_relic_count("relic_urn") > 0 else 0.0)

func _has_stone_tablet() -> bool:
	return _get_relic_count("relic_tablet") > 0

func _update_world_time_label() -> void:
	if not is_instance_valid(world_time_label) or not is_instance_valid(main_node):
		return
	var clock := fposmod(float(main_node.call("get_day_clock")), 1.0)
	var total_minutes := int(floor(clock * 24.0 * 60.0))
	var hour := int(total_minutes / 60) % 24
	var minute := total_minutes % 60
	var period := "AM" if hour < 12 else "PM"
	var display_hour := hour % 12
	if display_hour == 0:
		display_hour = 12
	world_time_label.text = "WORLD TIME  %02d:%02d %s" % [display_hour, minute, period]

func set_world_title(world_name: String) -> void:
	if title_label:
		title_label.text = "TERRA  •  " + world_name.to_upper()

func _on_inventory_changed(items: Dictionary, status: String) -> void:
	if inventory_label:
		inventory_label.text = "BACKPACK\nWood %d  Soil %d\nStone %d  Sand %d\nClay %d  Iron %d\nCoal %d  Gold %d\nCrystal %d\nSea glass %d  Pearls %d\nAbyssal crystal %d  Glow kelp %d\nRelics %d" % [
			int(items.get("wood", 0)), int(items.get("soil", 0)),
			int(items.get("stone", 0)), int(items.get("sand", 0)),
			int(items.get("clay", 0)), int(items.get("iron_ore", 0)),
			int(items.get("coal", 0)), int(items.get("gold_ore", 0)),
			int(items.get("crystal", 0)), int(items.get("sea_glass", 0)),
			int(items.get("pearl", 0)), int(items.get("abyssal_crystal", 0)), int(items.get("glow_kelp", 0)), int(items.get("relic_compass", 0)) + int(items.get("relic_urn", 0)) + int(items.get("relic_tablet", 0)) + int(items.get("ancient_artifact", 0))
		]
	if status_label:
		status_label.text = status

func _save_world() -> void:
	if is_instance_valid(main_node):
		var saved := bool(main_node.call("save_world"))
		_on_inventory_changed(survival.get("inventory"), "World saved." if saved else "Save failed. Check the game log.")



func _focus_first_window_control(window: Window) -> void:
	if not is_instance_valid(window):
		return
	_style_controller_focus_tree(window)
	for node in window.find_children("*", "Control", true, false):
		var control := node as Control
		if control and control.visible and control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree():
			control.grab_focus()
			return


func _style_controller_focus_tree(parent: Node) -> void:
	var focus_style := StyleBoxFlat.new()
	focus_style.bg_color = Color(0.36, 0.20, 0.62, 0.18)
	focus_style.border_color = Color(0.78, 0.66, 1.0, 0.98)
	focus_style.set_border_width_all(2)
	focus_style.set_corner_radius_all(7)
	focus_style.content_margin_left = 5.0
	focus_style.content_margin_right = 5.0
	focus_style.content_margin_top = 3.0
	focus_style.content_margin_bottom = 3.0
	_apply_controller_focus_style(parent, focus_style)


func _apply_controller_focus_style(node: Node, focus_style: StyleBox) -> void:
	if node is Control:
		var control := node as Control
		if control is Button:
			control.focus_mode = Control.FOCUS_ALL
		if control.focus_mode != Control.FOCUS_NONE:
			control.add_theme_stylebox_override("focus", focus_style)
	for child in node.get_children():
		_apply_controller_focus_style(child, focus_style)

func _open_backpack_menu() -> void:
	var window := Window.new()
	window.title = "Terra Backpack & Crafting"
	window.size = Vector2i(560, 620)
	window.transient = true
	window.exclusive = true
	window.unresizable = false
	add_child(window)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "BACKPACK  •  MATERIALS & CRAFTING"
	heading.add_theme_font_size_override("font_size", 20)
	layout.add_child(heading)
	var inventory_scroll := ScrollContainer.new()
	inventory_scroll.custom_minimum_size = Vector2(0, 170)
	inventory_scroll.follow_focus = true
	layout.add_child(inventory_scroll)
	var inventory_grid := GridContainer.new()
	inventory_grid.columns = 2
	inventory_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_scroll.add_child(inventory_grid)
	var inventory_filter := OptionButton.new()
	inventory_filter.add_item("ALL ITEMS")
	inventory_filter.add_item("MATERIALS")
	inventory_filter.add_item("TOOLS")
	inventory_filter.add_item("EQUIPMENT")
	inventory_filter.add_item("CONSUMABLES")
	layout.add_child(inventory_filter)
	var inventory_sort := OptionButton.new()
	inventory_sort.add_item("SORT: NAME")
	inventory_sort.add_item("SORT: QUANTITY")
	inventory_sort.add_item("SORT: CATEGORY")
	layout.add_child(inventory_sort)
	var selected_inventory_category := "ALL"
	var selected_inventory_sort := "NAME"
	var inventory_preferences := ConfigFile.new()
	if inventory_preferences.load("user://terra_inventory.cfg") == OK:
		selected_inventory_category = String(inventory_preferences.get_value("view", "category", "ALL"))
		selected_inventory_sort = String(inventory_preferences.get_value("view", "sort", "NAME"))
	var category_options := ["ALL", "MATERIALS", "TOOLS", "EQUIPMENT", "CONSUMABLES"]
	var sort_options := ["NAME", "QUANTITY", "CATEGORY"]
	if not category_options.has(selected_inventory_category):
		selected_inventory_category = "ALL"
	if not sort_options.has(selected_inventory_sort):
		selected_inventory_sort = "NAME"
	inventory_filter.select(category_options.find(selected_inventory_category))
	inventory_sort.select(sort_options.find(selected_inventory_sort))
	var item_detail_title := Label.new()
	item_detail_title.text = "SELECT AN ITEM"
	item_detail_title.add_theme_font_size_override("font_size", 16)
	layout.add_child(item_detail_title)
	var item_detail_text := Label.new()
	item_detail_text.text = "Choose an item to view its description, category, and available action."
	item_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_detail_text.custom_minimum_size = Vector2(0, 48)
	layout.add_child(item_detail_text)
	var storage_heading := Label.new()
	storage_heading.text = "WORLD STORAGE  •  SAVED WITH THIS WORLD"
	storage_heading.add_theme_font_size_override("font_size", 15)
	layout.add_child(storage_heading)
	var storage_summary := Label.new()
	storage_summary.text = "Storage is empty."
	storage_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	storage_summary.custom_minimum_size = Vector2(0, 42)
	layout.add_child(storage_summary)
	var storage_actions := HBoxContainer.new()
	var store_one_button := Button.new()
	store_one_button.text = "STORE 1"
	store_one_button.custom_minimum_size = Vector2(0, 42)
	store_one_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_one_button.pressed.connect(func():
		if not selected_inventory_item.is_empty() and bool(survival.call("transfer_to_storage", selected_inventory_item, 1)):
			_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
			if is_instance_valid(main_node):
				main_node.call("save_world")
			storage_summary.text = _format_storage_summary()
	)
	storage_actions.add_child(store_one_button)
	var store_all_button := Button.new()
	store_all_button.text = "STORE ALL"
	store_all_button.custom_minimum_size = Vector2(0, 42)
	store_all_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_all_button.pressed.connect(func():
		if not selected_inventory_item.is_empty():
			var count := int(survival.get("inventory").get(selected_inventory_item, 0))
			if count > 0 and bool(survival.call("transfer_to_storage", selected_inventory_item, count)):
				_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
				if is_instance_valid(main_node):
					main_node.call("save_world")
				storage_summary.text = _format_storage_summary()
	)
	storage_actions.add_child(store_all_button)
	var retrieve_one_button := Button.new()
	retrieve_one_button.text = "TAKE 1"
	retrieve_one_button.custom_minimum_size = Vector2(0, 42)
	retrieve_one_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retrieve_one_button.pressed.connect(func():
		if not selected_inventory_item.is_empty() and bool(survival.call("transfer_from_storage", selected_inventory_item, 1)):
			_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
			if is_instance_valid(main_node):
				main_node.call("save_world")
			storage_summary.text = _format_storage_summary()
	)
	storage_actions.add_child(retrieve_one_button)
	var retrieve_all_button := Button.new()
	retrieve_all_button.text = "TAKE ALL"
	retrieve_all_button.custom_minimum_size = Vector2(0, 42)
	retrieve_all_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retrieve_all_button.pressed.connect(func():
		if not selected_inventory_item.is_empty():
			var count := int(survival.get("storage").get(selected_inventory_item, 0))
			if count > 0 and bool(survival.call("transfer_from_storage", selected_inventory_item, count)):
				_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
				if is_instance_valid(main_node):
					main_node.call("save_world")
				storage_summary.text = _format_storage_summary()
	)
	storage_actions.add_child(retrieve_all_button)
	layout.add_child(storage_actions)
	storage_summary.text = _format_storage_summary()
	inventory_filter.item_selected.connect(func(index: int):
		selected_inventory_category = category_options[index]
		_save_backpack_view_preferences(selected_inventory_category, selected_inventory_sort)
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	inventory_sort.item_selected.connect(func(index: int):
		selected_inventory_sort = sort_options[index]
		_save_backpack_view_preferences(selected_inventory_category, selected_inventory_sort)
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	var equipment_heading := Label.new()
	equipment_heading.text = "EQUIPMENT"
	equipment_heading.add_theme_font_size_override("font_size", 18)
	layout.add_child(equipment_heading)
	var equipment_row := HBoxContainer.new()
	var torch_button := Button.new()
	torch_button.text = "EQUIP / PUT AWAY TORCH"
	torch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	torch_button.custom_minimum_size = Vector2(0, 48)
	torch_button.pressed.connect(func():
		survival.call("toggle_torch")
		_sync_backpack_equipment_button(torch_button, "torch", "held_torch", "EQUIP TORCH", "PUT AWAY TORCH")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(torch_button, "torch", "held_torch", "EQUIP TORCH", "PUT AWAY TORCH")
	equipment_row.add_child(torch_button)
	var flashlight_button := Button.new()
	flashlight_button.text = "FLASHLIGHT ON / OFF"
	flashlight_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flashlight_button.custom_minimum_size = Vector2(0, 48)
	flashlight_button.pressed.connect(func():
		survival.call("toggle_flashlight")
		_sync_backpack_equipment_button(flashlight_button, "flashlight", "held_flashlight", "FLASHLIGHT ON", "FLASHLIGHT OFF")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(flashlight_button, "flashlight", "held_flashlight", "FLASHLIGHT ON", "FLASHLIGHT OFF")
	equipment_row.add_child(flashlight_button)
	var campfire_button := Button.new()
	campfire_button.text = "PLACE CAMPFIRE"
	campfire_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campfire_button.custom_minimum_size = Vector2(0, 48)
	campfire_button.pressed.connect(func():
		survival.call("place_campfire")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	equipment_row.add_child(campfire_button)
	var diving_suit_button := Button.new()
	diving_suit_button.text = "EQUIP / REMOVE DIVING SUIT"
	diving_suit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diving_suit_button.custom_minimum_size = Vector2(0, 48)
	diving_suit_button.pressed.connect(func():
		survival.call("toggle_diving_suit")
		_sync_backpack_equipment_button(diving_suit_button, "diving_suit", "diving_suit_equipped", "EQUIP DIVING SUIT", "REMOVE DIVING SUIT")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(diving_suit_button, "diving_suit", "diving_suit_equipped", "EQUIP DIVING SUIT", "REMOVE DIVING SUIT")
	layout.add_child(equipment_row)
	layout.add_child(diving_suit_button)
	var swim_fins_button := Button.new()
	swim_fins_button.text = "EQUIP / REMOVE SWIM FINS"
	swim_fins_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	swim_fins_button.custom_minimum_size = Vector2(0, 48)
	swim_fins_button.pressed.connect(func():
		survival.call("toggle_swim_fins")
		_sync_backpack_equipment_button(swim_fins_button, "swim_fins", "swim_fins_equipped", "EQUIP SWIM FINS", "REMOVE SWIM FINS")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(swim_fins_button, "swim_fins", "swim_fins_equipped", "EQUIP SWIM FINS", "REMOVE SWIM FINS")
	layout.add_child(swim_fins_button)
	var rebreather_button := Button.new()
	rebreather_button.text = "EQUIP / REMOVE ABYSSAL REBREATHER"
	rebreather_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rebreather_button.custom_minimum_size = Vector2(0, 48)
	rebreather_button.pressed.connect(func():
		survival.call("toggle_abyssal_rebreather")
		_sync_backpack_equipment_button(rebreather_button, "abyssal_rebreather", "abyssal_rebreather_equipped", "EQUIP REBREATHER", "REMOVE REBREATHER")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(rebreather_button, "abyssal_rebreather", "abyssal_rebreather_equipped", "EQUIP REBREATHER", "REMOVE REBREATHER")
	layout.add_child(rebreather_button)
	var lantern_button := Button.new()
	lantern_button.text = "ABYSSAL LANTERN ON / OFF"
	lantern_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lantern_button.custom_minimum_size = Vector2(0, 48)
	lantern_button.pressed.connect(func():
		survival.call("toggle_abyssal_lantern")
		_sync_backpack_equipment_button(lantern_button, "abyssal_lantern", "held_abyssal_lantern", "ABYSSAL LANTERN ON", "ABYSSAL LANTERN OFF")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(lantern_button, "abyssal_lantern", "held_abyssal_lantern", "ABYSSAL LANTERN ON", "ABYSSAL LANTERN OFF")
	layout.add_child(lantern_button)
	var kelp_flare_button := Button.new()
	kelp_flare_button.text = "GLOW KELP FLARE ON / OFF"
	kelp_flare_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kelp_flare_button.custom_minimum_size = Vector2(0, 48)
	kelp_flare_button.pressed.connect(func():
		survival.call("toggle_glow_kelp_flare")
		_sync_backpack_equipment_button(kelp_flare_button, "glow_kelp_flare", "held_glow_kelp_flare", "GLOW KELP FLARE ON", "GLOW KELP FLARE OFF")
		_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	)
	_sync_backpack_equipment_button(kelp_flare_button, "glow_kelp_flare", "held_glow_kelp_flare", "GLOW KELP FLARE ON", "GLOW KELP FLARE OFF")
	layout.add_child(kelp_flare_button)
	var recipe_heading := Label.new()
	recipe_heading.text = "CRAFTING RECIPES"
	recipe_heading.add_theme_font_size_override("font_size", 18)
	layout.add_child(recipe_heading)
	var recipe_filter := OptionButton.new()
	recipe_filter.add_item("ALL RECIPES")
	recipe_filter.add_item("BUILDING")
	recipe_filter.add_item("LIGHTING")
	recipe_filter.add_item("DIVING")
	recipe_filter.add_item("OTHER")
	layout.add_child(recipe_filter)
	var recipe_scroll := ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_scroll.follow_focus = true
	layout.add_child(recipe_scroll)
	var recipe_list := VBoxContainer.new()
	recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_scroll.add_child(recipe_list)
	var recipes: Dictionary = survival.call("get_crafting_recipes")
	var recipe_buttons: Array[Button] = []
	for recipe_id in recipes.keys():
		var recipe: Dictionary = recipes[recipe_id]
		var row := HBoxContainer.new()
		var recipe_category := _get_recipe_category(String(recipe_id))
		row.set_meta("terra_recipe_category", recipe_category)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = "%s  ×%d" % [String(recipe.get("name", recipe_id)), int(recipe.get("output", 1))]
		details.add_child(title)
		var ingredients: Array[String] = []
		for material in recipe.get("cost", {}).keys():
			ingredients.append("%s ×%d" % [String(material).replace("_", " "), int(recipe["cost"][material])])
		var description := Label.new()
		description.text = ", ".join(ingredients) + "  •  " + String(recipe.get("description", ""))
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(description)
		row.add_child(details)
		var craft_button := Button.new()
		craft_button.text = "CRAFT"
		craft_button.custom_minimum_size = Vector2(112, 48)
		craft_button.set_meta("terra_recipe_cost", recipe.get("cost", {}))
		craft_button.set_meta("terra_recipe_name", String(recipe.get("name", recipe_id)))
		craft_button.pressed.connect(func():
			if not _can_afford_recipe(recipe.get("cost", {})):
				if is_instance_valid(status_label):
					status_label.text = "Not enough materials for %s." % String(recipe.get("name", recipe_id))
				return
			var crafted = survival.call("craft_item", String(recipe_id))
			_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
			_refresh_recipe_availability(recipe_buttons)
			if is_instance_valid(status_label):
				status_label.text = "%s crafted." % String(recipe.get("name", recipe_id)) if crafted != false else "Could not craft %s." % String(recipe.get("name", recipe_id))
		)
		recipe_buttons.append(craft_button)
		row.add_child(craft_button)
		recipe_list.add_child(row)
		var separator := HSeparator.new()
		separator.set_meta("terra_recipe_category", recipe_category)
		recipe_list.add_child(separator)
	recipe_filter.item_selected.connect(func(index: int):
		var selected_category: String = String(["ALL", "BUILDING", "LIGHTING", "DIVING", "OTHER"][index])
		for entry in recipe_list.get_children():
			var entry_category := String(entry.get_meta("terra_recipe_category", "OTHER"))
			entry.visible = selected_category == "ALL" or entry_category == selected_category
	)
	_refresh_backpack_inventory(inventory_grid, selected_inventory_category, item_detail_title, item_detail_text, selected_inventory_sort)
	_refresh_recipe_availability(recipe_buttons)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _get_recipe_category(recipe_id: String) -> String:
	match recipe_id:
		"wood_plank", "stone_brick", "campfire_kit":
			return "BUILDING"
		"torch", "flashlight", "abyssal_lantern", "glow_kelp_flare":
			return "LIGHTING"
		"diving_suit", "swim_fins", "abyssal_rebreather", "oxygen_capsule":
			return "DIVING"
		_:
			return "OTHER"


func _can_afford_recipe(cost: Dictionary) -> bool:
	if not is_instance_valid(survival):
		return false
	var items: Dictionary = survival.get("inventory")
	for material in cost.keys():
		if int(items.get(material, 0)) < int(cost[material]):
			return false
	return true


func _refresh_recipe_availability(buttons: Array[Button]) -> void:
	for button in buttons:
		if not is_instance_valid(button):
			continue
		var cost: Dictionary = button.get_meta("terra_recipe_cost", {})
		var recipe_name := String(button.get_meta("terra_recipe_name", "Recipe"))
		var can_craft := _can_afford_recipe(cost)
		button.disabled = not can_craft
		button.text = "CRAFT" if can_craft else "NEED MATERIALS"
		var missing: Array[String] = []
		if is_instance_valid(survival):
			var items: Dictionary = survival.get("inventory")
			for material in cost.keys():
				var required := int(cost[material])
				var owned := int(items.get(material, 0))
				if owned < required:
					missing.append("%s %d/%d" % [String(material).replace("_", " "), owned, required])
		button.tooltip_text = "Ready to craft %s." % recipe_name if can_craft else "Missing: " + ", ".join(missing)


func _sync_backpack_equipment_button(button: Button, item_key: String, state_key: String, ready_text: String, active_text: String) -> void:
	if not is_instance_valid(button) or not is_instance_valid(survival):
		return
	var items: Dictionary = survival.get("inventory")
	var owned_count := int(items.get(item_key, 0))
	var state_value = survival.get(state_key)
	var is_active := is_instance_valid(state_value) if state_value is Node else int(state_value) > 0
	button.text = active_text if is_active else ready_text
	button.disabled = not is_active and owned_count < 1
	button.tooltip_text = active_text if is_active else ("Available in backpack: %d" % owned_count if owned_count > 0 else "Craft or find this item first.")


func _get_inventory_category(item_id: String) -> String:
	if item_id in ["oxygen_capsule"]:
		return "CONSUMABLES"
	if item_id in ["torch", "flashlight", "campfire_kit", "glow_kelp_flare", "abyssal_lantern"]:
		return "TOOLS"
	if item_id.ends_with("_equipped") or item_id in ["diving_suit", "swim_fins", "abyssal_rebreather"]:
		return "EQUIPMENT"
	return "MATERIALS"


func _format_storage_summary() -> String:
	if not is_instance_valid(survival):
		return "Storage unavailable."
	var stored: Dictionary = survival.get("storage")
	var names := stored.keys()
	names.sort()
	if names.is_empty():
		return "Storage is empty. Select an item, then choose STORE 1 or STORE ALL."
	var lines: Array[String] = []
	for item in names:
		var count := int(stored[item])
		if count > 0:
			lines.append("%s × %d" % [String(item).replace("_", " ").capitalize(), count])
	return "Stored items: " + "  •  ".join(lines)


func _get_inventory_item_description(item_id: String) -> String:
	match item_id:
		"oxygen_capsule":
			return "Emergency air supply. Use underwater to restore up to 20 seconds of oxygen; cannot be used when air is full."
		"diving_suit":
			return "Reinforced diving protection. Equip it to increase maximum underwater oxygen."
		"swim_fins":
			return "Reinforced fins. Equip them to swim faster horizontally underwater."
		"abyssal_rebreather":
			return "Abyssal breathing equipment. Equip it to increase maximum underwater oxygen."
		"abyssal_lantern":
			return "Abyssal light source. Toggle it to illuminate nearby underwater terrain."
		"glow_kelp_flare":
			return "Reusable bioluminescent flare. Toggle it to provide soft teal light."
		"torch":
			return "Portable light source that can be equipped or put away."
		"flashlight":
			return "Directional exploration light. Toggle it on or off."
		"campfire_kit":
			return "Placeable campfire kit for a warm, persistent light source."
		_:
			return "Collected world resource or crafting material. Keep it for recipes and future survival equipment."


func _save_backpack_view_preferences(category: String, sort_mode: String) -> void:
	var preferences := ConfigFile.new()
	preferences.set_value("view", "category", category)
	preferences.set_value("view", "sort", sort_mode)
	var save_error := preferences.save("user://terra_inventory.cfg")
	if save_error != OK and is_instance_valid(status_label):
		status_label.text = "Could not save backpack view preferences."


func _refresh_backpack_inventory(grid: GridContainer, category: String = "ALL", detail_title: Label = null, detail_text: Label = null, sort_mode: String = "NAME") -> void:
	for child in grid.get_children():
		child.queue_free()
	if not is_instance_valid(survival):
		return
	var items: Dictionary = survival.get("inventory")
	var item_names := items.keys()
	item_names.sort()
	if sort_mode == "QUANTITY":
		item_names.sort_custom(func(a: Variant, b: Variant) -> bool:
			var count_a := int(items[a])
			var count_b := int(items[b])
			return String(a) < String(b) if count_a == count_b else count_a > count_b
		)
	elif sort_mode == "CATEGORY":
		item_names.sort_custom(func(a: Variant, b: Variant) -> bool:
			var category_a := _get_inventory_category(String(a))
			var category_b := _get_inventory_category(String(b))
			return String(a) < String(b) if category_a == category_b else category_a < category_b
		)
	for item in item_names:
		if category != "ALL" and _get_inventory_category(String(item)) != category:
			continue
		var item_button := Button.new()
		var item_count := int(items[item])
		item_button.text = "%s   × %d" % [String(item).replace("_", " ").capitalize(), item_count]
		item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_button.custom_minimum_size = Vector2(0, 42)
		item_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item_button.pressed.connect(func(selected_item: String = String(item), count: int = item_count):
			selected_inventory_item = selected_item
			var display_name := selected_item.replace("_", " ").capitalize()
			if is_instance_valid(status_label):
				status_label.text = "%s selected  •  Quantity: %d" % [display_name, count]
			if is_instance_valid(detail_title):
				detail_title.text = "%s  × %d" % [display_name, count]
			if is_instance_valid(detail_text):
				var action_hint := " Use the row's USE control while underwater." if selected_item == "oxygen_capsule" else ""
				detail_text.text = "%s  •  %s.%s" % [_get_inventory_category(selected_item).capitalize(), _get_inventory_item_description(selected_item), action_hint]
		)
		grid.add_child(item_button)
		if String(item) == "oxygen_capsule":
			var use_button := Button.new()
			use_button.text = "USE"
			use_button.custom_minimum_size = Vector2(0, 42)
			use_button.disabled = item_count < 1 or not is_underwater or oxygen_remaining >= _get_max_oxygen_seconds()
			use_button.tooltip_text = "Use one capsule while underwater to restore up to 20 seconds of oxygen."
			use_button.pressed.connect(func():
				_use_oxygen_capsule()
				_refresh_backpack_inventory(grid)
			)
			grid.add_child(use_button)

func _open_exploration_map() -> void:
	var window := Window.new()
	window.title = "Terra Exploration Map"
	window.size = Vector2i(620, 680)
	window.min_size = Vector2i(360, 420)
	window.transient = true
	window.exclusive = true
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "LOCAL TERRAIN  •  NORTH UP"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 18)
	layout.add_child(heading)
	var map_view := Control.new()
	map_view.name = "ExplorationMap"
	map_view.set_script(load("res://scripts/exploration_map.gd"))
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.custom_minimum_size = Vector2(280, 280)
	map_view.call("configure", main_node.get("world"), player, main_node.get("map_markers"), main_node.get("explored_cells"), main_node)
	map_view.call("set_resource_markers", main_node.call("get_discovered_resources"))
	map_view.call("set_landmark_markers", main_node.call("get_discovered_landmarks"))
	layout.add_child(map_view)
	var waypoint_row := HBoxContainer.new()
	var marker_list := Label.new()
	marker_list.text = _format_map_markers()
	marker_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	marker_list.custom_minimum_size = Vector2(0, 42)
	var waypoint_name := LineEdit.new()
	waypoint_name.placeholder_text = "Waypoint name"
	waypoint_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	waypoint_row.add_child(waypoint_name)
	var add_waypoint := Button.new()
	add_waypoint.text = "MARK HERE"
	add_waypoint.custom_minimum_size = Vector2(112, 44)
	add_waypoint.pressed.connect(func():
		if bool(main_node.call("add_map_marker", waypoint_name.text)):
			waypoint_name.clear()
			map_view.call("set_markers", main_node.get("map_markers"))
			marker_list.text = _format_map_markers()
			_on_inventory_changed(survival.get("inventory"), "Waypoint saved to this world.")
		else:
			_on_inventory_changed(survival.get("inventory"), "Enter a name. A world can hold up to 20 waypoints.")
	)
	waypoint_row.add_child(add_waypoint)
	var remove_waypoint := Button.new()
	remove_waypoint.text = "REMOVE LAST"
	remove_waypoint.custom_minimum_size = Vector2(112, 44)
	remove_waypoint.pressed.connect(func():
		var markers: Array = main_node.get("map_markers")
		if not markers.is_empty() and bool(main_node.call("remove_map_marker", markers.size() - 1)):
			map_view.call("set_markers", main_node.get("map_markers"))
			marker_list.text = _format_map_markers()
			_on_inventory_changed(survival.get("inventory"), "Last waypoint removed.")
	)
	waypoint_row.add_child(remove_waypoint)
	layout.add_child(waypoint_row)
	layout.add_child(marker_list)
	var legend := Label.new()
	legend.text = "Discovered terrain is colored; unexplored terrain stays dark. Resource dots show nearby materials. Gold P markers show discovered landmarks such as Ancient Standing Stones."
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(legend)
	var close_button := Button.new()
	close_button.text = "CLOSE MAP"
	close_button.custom_minimum_size = Vector2(0, 46)
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _open_landmark_journal() -> void:
	var window := Window.new()
	window.title = "Terra Discovery & Relic Journal"
	window.size = Vector2i(520, 560)
	window.transient = true
	window.exclusive = true
	window.unresizable = false
	add_child(window)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "UNDERWATER RELIC COLLECTION"
	heading.add_theme_font_size_override("font_size", 20)
	layout.add_child(heading)
	var help := Label.new()
	help.text = "Recover the three ancient relic types from submerged ruin chests. Each relic grants a survival benefit and remains in your saved backpack."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(help)
	var relic_inventory: Dictionary = survival.get("inventory")
	var relic_rows := [
		["relic_compass", "Tidal Compass", "A corroded navigator's instrument. Adds 5 seconds of oxygen."],
		["relic_urn", "Abyssal Urn", "A small ceremonial vessel. Speeds surface oxygen recovery by 2 seconds per second."],
		["relic_tablet", "Stone Tablet", "A carved fragment. Strengthens emergency ascent assistance."]
	]
	var collected := 0
	var relic_total := 0
	for relic in relic_rows:
		var count := int(relic_inventory.get(relic[0], 0))
		relic_total += count
		if count > 0:
			collected += 1
	var collection_progress := Label.new()
	collection_progress.text = "COLLECTION: %d / 3 RELIC TYPES  •  %d TOTAL" % [collected, relic_total]
	collection_progress.add_theme_color_override("font_color", Color(0.88, 0.72, 0.36))
	layout.add_child(collection_progress)
	for relic in relic_rows:
		var relic_count := int(relic_inventory.get(relic[0], 0))
		var relic_label := Label.new()
		relic_label.text = "%s  %s  ×%d\\n%s" % ["✓" if relic_count > 0 else "◇", relic[1], relic_count, relic[2]]
		relic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		layout.add_child(relic_label)
	layout.add_child(HSeparator.new())
	var landmark_heading := Label.new()
	landmark_heading.text = "DISCOVERED LANDMARKS"
	landmark_heading.add_theme_font_size_override("font_size", 18)
	layout.add_child(landmark_heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(entries)
	var landmarks: Array = main_node.call("get_discovered_landmarks")
	if landmarks.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No landmarks discovered yet. Explore the world to find ancient places."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries.add_child(empty_label)
	else:
		for landmark in landmarks:
			if not landmark is Dictionary:
				continue
			var row := HBoxContainer.new()
			var details := Label.new()
			var landmark_name := String(landmark.get("name", "Unknown landmark"))
			var landmark_type := String(landmark.get("type", "unknown")).replace("_", " ").to_upper()
			details.text = "%s\\n%s  •  X %.0f  Z %.0f" % [landmark_name, landmark_type, float(landmark.get("x", 0.0)), float(landmark.get("z", 0.0))]
			details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			details.custom_minimum_size = Vector2(0, 56)
			row.add_child(details)
			var waypoint_button := Button.new()
			waypoint_button.text = "SAVE WAYPOINT"
			waypoint_button.custom_minimum_size = Vector2(132, 46)
			waypoint_button.pressed.connect(func():
				var added := bool(main_node.call("add_map_marker_at_position", landmark_name, float(landmark.get("x", 0.0)), float(landmark.get("z", 0.0))))
				_on_inventory_changed(survival.get("inventory"), "Landmark waypoint saved. Find it on the map." if added else "Waypoint limit reached (20), or landmark name unavailable.")
			)
			row.add_child(waypoint_button)
			entries.add_child(row)
			entries.add_child(HSeparator.new())
	var close_button := Button.new()
	close_button.text = "CLOSE JOURNAL"
	close_button.custom_minimum_size = Vector2(0, 46)
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _format_map_markers() -> String:
	var markers: Array = main_node.get("map_markers")
	if markers.is_empty():
		return "No waypoints saved yet."
	var lines: Array[String] = ["WAYPOINTS"]
	for index in range(markers.size()):
		var marker: Dictionary = markers[index]
		lines.append("%d. %s  (%.0f, %.0f)" % [index + 1, String(marker.get("name", "Marker")), float(marker.get("x", 0.0)), float(marker.get("z", 0.0))])
	return "\n".join(lines)

func _open_weather_menu() -> void:
	var window := Window.new()
	window.title = "Terra Weather"
	window.size = Vector2i(360, 300)
	window.transient = true
	window.exclusive = true
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "ATMOSPHERIC CONDITIONS"
	layout.add_child(heading)
	var help := Label.new()
	help.text = "Choose clear skies, overcast clouds, or rain. Weather changes lighting and atmosphere without altering terrain or saves."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(help)
	for weather in ["clear", "overcast", "rain"]:
		var choice := Button.new()
		choice.text = weather.to_upper()
		choice.custom_minimum_size = Vector2(0, 46)
		choice.pressed.connect(func():
			if is_instance_valid(main_node.get("weather_controller")):
				main_node.call("set_world_weather", weather)
				_on_inventory_changed(survival.get("inventory"), "Weather saved: %s." % weather)
			window.queue_free()
		)
		layout.add_child(choice)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _open_quality_menu() -> void:
	var window := Window.new()
	window.title = "Graphics Quality"
	window.size = Vector2i(360, 260)
	window.transient = true
	window.exclusive = true
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "CHOOSE A PERFORMANCE PRESET"
	layout.add_child(heading)
	for preset in ["low", "medium", "high"]:
		var choice := Button.new()
		choice.text = preset.to_upper() + ("  •  CURRENT" if preset == String(main_node.get("quality_level")) else "")
		choice.custom_minimum_size = Vector2(0, 44)
		choice.pressed.connect(func():
			if bool(main_node.call("set_graphics_quality", preset)):
				_on_inventory_changed(survival.get("inventory"), "Graphics quality: %s." % preset)
				window.queue_free()
		)
		layout.add_child(choice)
	var note := Label.new()
	note.text = "Low reduces foliage and disables sun shadows. High restores full scatter."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(note)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _open_world_menu() -> void:
	var window := Window.new()
	window.title = "Terra World Library"
	window.size = Vector2i(520, 620)
	window.transient = true
	window.exclusive = true
	window.unresizable = false
	add_child(window)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "YOUR WORLDS"
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	var create_row := HBoxContainer.new()
	var name_input := LineEdit.new()
	name_input.placeholder_text = "New world name"
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_row.add_child(name_input)
	var create_button := Button.new()
	create_button.text = "CREATE"
	create_button.pressed.connect(func():
		if bool(main_node.call("create_new_world", name_input.text)):
			window.queue_free()
		else:
			_on_inventory_changed(survival.get("inventory"), "Could not create that world.")
	)
	create_row.add_child(create_button)
	layout.add_child(create_row)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var worlds_list := VBoxContainer.new()
	worlds_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(worlds_list)
	var worlds: Array = main_node.call("get_world_library")
	for world_info in worlds:
		var world_id := String(world_info.get("id", ""))
		var world_name := String(world_info.get("name", world_id))
		var row := VBoxContainer.new()
		var row_title := Label.new()
		row_title.text = world_name + ("  •  CURRENT" if world_id == String(main_node.get("world_id")) else "")
		row.add_child(row_title)
		var actions := HBoxContainer.new()
		var load_button := Button.new()
		load_button.text = "OPEN"
		load_button.pressed.connect(func():
			if bool(main_node.call("switch_world", world_id)):
				window.queue_free()
		)
		actions.add_child(load_button)
		var rename_input := LineEdit.new()
		rename_input.text = world_name
		rename_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(rename_input)
		var rename_button := Button.new()
		rename_button.text = "RENAME"
		rename_button.pressed.connect(func():
			if bool(main_node.call("rename_world", world_id, rename_input.text)):
				row_title.text = rename_input.text
				_on_inventory_changed(survival.get("inventory"), "World renamed.")
			else:
				_on_inventory_changed(survival.get("inventory"), "Enter a valid world name.")
		)
		actions.add_child(rename_button)
		var delete_button := Button.new()
		delete_button.text = "DELETE"
		delete_button.disabled = worlds.size() <= 1
		delete_button.pressed.connect(func():
			var confirm := ConfirmationDialog.new()
			confirm.dialog_text = "Permanently delete '%s'? This cannot be undone." % world_name
			add_child(confirm)
			confirm.confirmed.connect(func():
				if bool(main_node.call("delete_world", world_id)):
					window.queue_free()
				else:
					_on_inventory_changed(survival.get("inventory"), "Could not delete that world.")
				confirm.queue_free()
			)
			confirm.canceled.connect(func(): confirm.queue_free())
			confirm.popup_centered()
		)
		actions.add_child(delete_button)
		row.add_child(actions)
		worlds_list.add_child(row)
		var separator := HSeparator.new()
		worlds_list.add_child(separator)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _open_creation_menu() -> void:
	var window := Window.new()
	window.title = "Terra Creation Tools"
	window.size = Vector2i(500, 520)
	window.transient = true
	window.exclusive = true
	window.unresizable = false
	add_child(window)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "SHAPE YOUR WORLD"
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	var help := Label.new()
	help.text = "Aim at the ground, then choose a tool. Each terrain/material edit can be undone."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(help)
	_add_creation_row(layout, window, ["RAISE", "LOWER", "FLATTEN", "SMOOTH"], ["raise", "lower", "flatten", "smooth"])
	_add_creation_row(layout, window, ["PAINT GRASS", "FOUNDATION", "WALL", "PILLAR"], ["paint", "foundation", "wall", "pillar"])
	_add_creation_row(layout, window, ["UNDO", "REDO"], ["undo", "redo"])
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)

func _add_creation_row(layout: VBoxContainer, window: Window, labels: Array, tools: Array) -> void:
	var row := HBoxContainer.new()
	for index in range(labels.size()):
		var tool_name := String(tools[index])
		var tool_button := Button.new()
		tool_button.text = String(labels[index])
		tool_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tool_button.custom_minimum_size = Vector2(0, 48)
		tool_button.pressed.connect(_run_creation_tool.bind(tool_name))
		row.add_child(tool_button)
	layout.add_child(row)

func _run_creation_tool(tool_name: String) -> void:
	if not is_instance_valid(main_node):
		return
	var success := false
	if tool_name == "undo":
		success = bool(main_node.call("undo_creation_edit"))
	elif tool_name == "redo":
		success = bool(main_node.call("redo_creation_edit"))
	else:
		success = bool(main_node.call("apply_creation_tool", tool_name))
	var message := "Applied %s." % tool_name if success else "Aim at nearby terrain or check the edit limit."
	_on_inventory_changed(survival.get("inventory"), message)

func _select_tool(tool_name: String) -> void:
	if survival:
		survival.call("set_tool", tool_name)

func _interact() -> void:
	var ship: Node = main_node.get("ship_system") if is_instance_valid(main_node) else null
	if is_instance_valid(ship) and not nearby_airlock_prompt.is_empty():
		if bool(ship.call("use_airlock")):
			nearby_airlock_prompt = String(ship.call("get_airlock_prompt"))
			return
	if is_instance_valid(ship) and not nearby_ship_station_id.is_empty():
		if bool(ship.call("activate_station", nearby_ship_station_id)):
			_open_ship_command_menu()
			return
	if is_instance_valid(ship) and not nearby_orbital_service_id.is_empty():
		_open_orbital_station_service(nearby_orbital_service_id, ship)
		return
	if survival:
		survival.call("interact")

func _jump() -> void:
	if not is_instance_valid(player):
		return
	var radial_gravity := player.get_node_or_null("PlanetGravity")
	if is_instance_valid(radial_gravity) and bool(radial_gravity.call("is_active")):
		radial_gravity.call("apply_jump")
	elif is_underwater:
		player.velocity.y = 3.0
	elif player.is_on_floor():
		player.velocity.y = 5.2

func _set_dive_vertical_input(value: float) -> void:
	dive_vertical_input = value

func _toggle_camera() -> void:
	if is_instance_valid(main_node) and main_node.has_method("_toggle_camera"):
		main_node.call("_toggle_camera")

func _load_controller_config() -> void:
	var config := ConfigFile.new()
	if config.load(controller_config_path) != OK:
		return
	var mapping_version := int(config.get_value("settings", "mapping_version", 1))
	var legacy_defaults := {"jump": 0, "interact": 1, "camera": 3, "ascend": 4, "dive": 5, "inventory": 8, "map": 2, "journal": 3, "worlds": 9, "cancel": 1}
	for action in controller_button_map.keys():
		var fallback_button := int(controller_button_map[action])
		var saved_button := int(config.get_value("buttons", String(action), fallback_button))
		if mapping_version < 2 and saved_button == int(legacy_defaults.get(action, fallback_button)):
			continue
		controller_button_map[action] = clampi(saved_button, 0, controller_button_names.size() - 1)
	controller_deadzone = clampf(float(config.get_value("settings", "deadzone", controller_deadzone)), 0.05, 0.40)
	controller_look_sensitivity = clampf(float(config.get_value("settings", "look_sensitivity", controller_look_sensitivity)), 2.0, 14.0)
	controller_vibration_enabled = bool(config.get_value("settings", "vibration", controller_vibration_enabled))
	if mapping_version < 2:
		_save_controller_config()


func _save_controller_config() -> void:
	var config := ConfigFile.new()
	for action in controller_button_map.keys():
		config.set_value("buttons", action, int(controller_button_map[action]))
	config.set_value("settings", "mapping_version", 2)
	config.set_value("settings", "deadzone", controller_deadzone)
	config.set_value("settings", "look_sensitivity", controller_look_sensitivity)
	config.set_value("settings", "vibration", controller_vibration_enabled)
	config.save(controller_config_path)

func _open_controller_settings() -> void:
	var window := Window.new()
	window.title = "Controller Settings"
	window.size = Vector2i(500, 820)
	window.transient = true
	window.exclusive = true
	add_child(window)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var heading := Label.new()
	heading.text = "PLAYSTATION / BLUETOOTH CONTROLLER"
	heading.add_theme_font_size_override("font_size", 18)
	layout.add_child(heading)
	var info := Label.new()
	info.text = "Pair your DualShock 4 in Android Bluetooth settings. Terra detects supported gamepads automatically."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(info)
	var device := Label.new()
	device.text = "Connected: " + (Input.get_joy_name(controller_id) if controller_id >= 0 else "No controller detected")
	layout.add_child(device)
	var profile_label := Label.new()
	profile_label.text = "CONTROL PROFILE"
	layout.add_child(profile_label)
	var profile_choice := OptionButton.new()
	profile_choice.add_item("PlayStation / DualShock")
	profile_choice.add_item("Xbox-style")
	profile_choice.item_selected.connect(func(index: int):
		var preset := [0, 2, 3, 4, 5] if index == 0 else [0, 2, 3, 4, 5]
		var actions := ["jump", "interact", "camera", "ascend", "dive"]
		for i in range(actions.size()):
			controller_button_map[actions[i]] = preset[i]
			_save_controller_config()
	)
	layout.add_child(profile_choice)
	var deadzone_label := Label.new()
	deadzone_label.text = "Stick dead zone: %.2f" % controller_deadzone
	layout.add_child(deadzone_label)
	var deadzone_slider := HSlider.new()
	deadzone_slider.min_value = 0.05
	deadzone_slider.max_value = 0.40
	deadzone_slider.step = 0.01
	deadzone_slider.value = controller_deadzone
	deadzone_slider.value_changed.connect(func(value: float):
		controller_deadzone = value
		deadzone_label.text = "Stick dead zone: %.2f" % value
		_save_controller_config()
	)
	layout.add_child(deadzone_slider)
	var sensitivity_label := Label.new()
	sensitivity_label.text = "Camera sensitivity: %.1f" % controller_look_sensitivity
	layout.add_child(sensitivity_label)
	var sensitivity_slider := HSlider.new()
	sensitivity_slider.min_value = 2.0
	sensitivity_slider.max_value = 14.0
	sensitivity_slider.step = 0.5
	sensitivity_slider.value = controller_look_sensitivity
	sensitivity_slider.value_changed.connect(func(value: float):
		controller_look_sensitivity = value
		sensitivity_label.text = "Camera sensitivity: %.1f" % value
		_save_controller_config()
	)
	layout.add_child(sensitivity_slider)
	var vibration_toggle := CheckBox.new()
	vibration_toggle.text = "Controller vibration feedback"
	vibration_toggle.button_pressed = controller_vibration_enabled
	vibration_toggle.toggled.connect(func(enabled: bool):
		controller_vibration_enabled = enabled
		_save_controller_config()
	)
	layout.add_child(vibration_toggle)
	for action in ["jump", "interact", "camera", "ascend", "dive", "inventory", "map", "journal", "worlds", "cancel"]:
		var row := HBoxContainer.new()
		var action_label := Label.new()
		action_label.text = action.capitalize()
		action_label.custom_minimum_size = Vector2(110, 36)
		row.add_child(action_label)
		var choice := OptionButton.new()
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for button_name in controller_button_names:
			choice.add_item(button_name)
		choice.select(clampi(int(controller_button_map[action]), 0, controller_button_names.size() - 1))
		choice.item_selected.connect(func(index: int, selected_action: String = action):
			controller_button_map[selected_action] = index
			_save_controller_config()
		)
		row.add_child(choice)
		layout.add_child(row)
	var close_button := Button.new()
	close_button.text = "DONE"
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)


func _apply_controller_deadzone(value: Vector2) -> Vector2:
	var strength := value.length()
	if strength <= controller_deadzone:
		return Vector2.ZERO
	var remapped_strength := (strength - controller_deadzone) / maxf(1.0 - controller_deadzone, 0.001)
	return value.normalized() * clampf(remapped_strength, 0.0, 1.0)


func _update_controller_input(delta: float) -> Vector2:
	var devices := Input.get_connected_joypads()
	if devices.is_empty():
		controller_id = -1
		controller_status_label.text = "Controller: not connected"
		controller_previous_buttons.clear()
		dive_vertical_input = 0.0
		return Vector2.ZERO
	controller_id = int(devices[0])
	controller_status_label.text = "Controller: " + Input.get_joy_name(controller_id)
	var menu_open := _close_topmost_menu(false)
	var cancel_down := _controller_button_down("cancel")
	var cancel_was_down := bool(controller_previous_buttons.get("cancel", false))
	if cancel_down and not cancel_was_down and menu_open:
		_close_topmost_menu(true)
	controller_previous_buttons["cancel"] = cancel_down
	if menu_open:
		dive_vertical_input = 0.0
		for action in ["jump", "interact", "camera", "ascend", "dive", "inventory", "map", "journal", "worlds"]:
			controller_previous_buttons[action] = _controller_button_down(action)
		return Vector2.ZERO
	var movement := _apply_controller_deadzone(Vector2(
		Input.get_joy_axis(controller_id, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(controller_id, JOY_AXIS_LEFT_Y)
	).limit_length(1.0))
	var look := _apply_controller_deadzone(Vector2(
		Input.get_joy_axis(controller_id, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(controller_id, JOY_AXIS_RIGHT_Y)
	))
	if not look.is_zero_approx():
		look_delta += look * controller_look_sensitivity * delta * 60.0
	var ascend_down := _controller_button_down("ascend")
	var dive_down := _controller_button_down("dive")
	dive_vertical_input = 1.0 if ascend_down and not dive_down else (-1.0 if dive_down and not ascend_down else 0.0)
	for action in ["jump", "interact", "camera", "inventory", "map", "journal", "worlds"]:
		var down := _controller_button_down(action)
		var was_down := bool(controller_previous_buttons.get(action, false))
		if down and not was_down:
			if action == "jump":
				_jump()
			elif action == "interact":
				_interact()
			elif action == "camera":
				_toggle_camera()
			elif action == "inventory":
				_open_backpack_menu()
			elif action == "map":
				_open_exploration_map()
			elif action == "journal":
				_open_landmark_journal()
			elif action == "worlds":
				_open_world_menu()
			if controller_vibration_enabled:
				Input.start_joy_vibration(controller_id, 0.18, 0.35, 0.12)
		controller_previous_buttons[action] = down
		if _close_topmost_menu(false):
			break
	controller_previous_buttons["ascend"] = ascend_down
	controller_previous_buttons["dive"] = dive_down
	return movement




func _close_topmost_menu(close_menu: bool) -> bool:
	var menu_windows: Array[Window] = []
	for child in get_children():
		if child is Window and child.visible:
			menu_windows.append(child)
	if menu_windows.is_empty():
		return false
	if close_menu:
		menu_windows[menu_windows.size() - 1].queue_free()
	return true

func _controller_button_down(action: String) -> bool:
	if controller_id < 0:
		return false
	return Input.is_joy_button_pressed(controller_id, int(controller_button_map.get(action, 0)))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().size.x * 0.42 and joystick_touch == -1:
				joystick_touch = event.index
				joystick_origin = event.position
			elif event.position.x >= get_viewport().size.x * 0.42 and look_touch == -1:
				look_touch = event.index
		else:
			if event.index == joystick_touch:
				joystick_touch = -1
				joystick_value = Vector2.ZERO
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == joystick_touch:
			joystick_value = (event.position - joystick_origin).limit_length(65.0) / 65.0
		elif event.index == look_touch:
			if not (is_instance_valid(main_node) and bool(main_node.get("ship_camera_active"))):
				look_delta += event.relative



func _open_ship_command_menu() -> void:
	var ship := main_node.get("ship_system") as Node
	if not is_instance_valid(ship):
		if is_instance_valid(status_label):
			status_label.text = "Ship systems are not available."
		return
	var window := Window.new()
	window.title = "TERRA EXPLORER  •  COMMAND CENTER"
	window.size = Vector2i(690, 760)
	window.min_size = Vector2i(520, 560)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "COMMAND CENTER  /  SHIP SYSTEMS"
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	var customization_row := HBoxContainer.new()
	layout.add_child(customization_row)
	var ship_name_input := LineEdit.new()
	ship_name_input.placeholder_text = "Vessel name"
	ship_name_input.text = String(ship.get("ship_name"))
	ship_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	customization_row.add_child(ship_name_input)
	var rename_button := Button.new()
	rename_button.text = "RENAME SHIP"
	rename_button.pressed.connect(func():
		var renamed := bool(ship.call("rename_ship", ship_name_input.text))
		if is_instance_valid(status_label):
			status_label.text = "Vessel designation saved." if renamed else "Enter a ship name first."
	)
	customization_row.add_child(rename_button)
	var paint_picker := ColorPickerButton.new()
	paint_picker.tooltip_text = "Customize exterior hull finish"
	paint_picker.color = ship.get("hull_color")
	paint_picker.color_changed.connect(Callable(ship, "set_hull_color"))
	customization_row.add_child(paint_picker)
	var report := Label.new()
	report.text = String(ship.call("get_status_report"))
	report.custom_minimum_size = Vector2(620, 190)
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report.add_theme_color_override("font_color", Color(0.60, 0.91, 0.96))
	layout.add_child(report)
	var science_readout := Label.new()
	science_readout.text = "SCIENCE / STATION OUTPUT\\nSelect a station to run diagnostics or a sensor scan."
	science_readout.custom_minimum_size = Vector2(620, 82)
	science_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(science_readout)
	var landing_assist := Label.new()
	landing_assist.text = "LANDING ASSIST  •  Deploy gear, descend slowly, keep touchdown speed below 8 m/s."
	landing_assist.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(landing_assist)
	var orbital_status_label := Label.new()
	orbital_status_label.text = "FRONTIER 01  •  NAVIGATION BEACON STANDBY"
	orbital_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(orbital_status_label)
	var docking_button := Button.new()
	docking_button.text = "REQUEST ORBITAL DOCKING"
	docking_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	docking_button.pressed.connect(func():
		var station_status: Dictionary = ship.call("get_orbital_station_status")
		var success := bool(ship.call("undock_from_orbital_station")) if bool(station_status.get("docked", false)) else bool(ship.call("request_orbital_docking"))
		if is_instance_valid(status_label):
			status_label.text = "Orbital station maneuver accepted." if success else "Docking denied: match orbit and approach speed first."
		report.text = String(ship.call("get_status_report"))
	)
	layout.add_child(docking_button)
	var telemetry_timer := Timer.new()
	telemetry_timer.wait_time = 0.5
	telemetry_timer.timeout.connect(func():
		if is_instance_valid(ship) and is_instance_valid(report):
			report.text = String(ship.call("get_status_report"))
			if is_instance_valid(landing_assist):
				var ship_velocity: Vector3 = ship.get("velocity")
				var vertical_speed := absf(ship_velocity.y) * 10.0
				var lateral_speed := Vector2(ship_velocity.x, ship_velocity.z).length() * 10.0
				var vertical_guidance := "VERTICAL OK" if vertical_speed <= 8.0 else "REDUCE DESCENT"
				var lateral_guidance := "DRIFT OK" if lateral_speed <= 5.0 else "BRAKE LATERAL DRIFT"
				landing_assist.text = "THERMAL %.0f%% (PEAK %.0f%%)  •  %s\\n" % [float(ship.get("thermal_load")), float(ship.get("peak_thermal_load")), "OVERHEAT" if float(ship.get("thermal_load")) >= 100.0 else ("HEATING" if float(ship.get("thermal_load")) > 10.0 else "NOMINAL")] + "LANDING  •  " + String(ship.get("landing_state")) + "  •  GEAR " + ("DOWN" if bool(ship.get("landing_gear_deployed")) else "UP") + "\nVERTICAL %.1f / 8 m/s  •  LATERAL %.1f / 5 m/s\n%s  •  %s" % [vertical_speed, lateral_speed, vertical_guidance, lateral_guidance]
			if is_instance_valid(orbital_status_label):
				var station_status: Dictionary = ship.call("get_orbital_station_status")
				if bool(station_status.get("available", false)):
					orbital_status_label.text = "FRONTIER 01  •  RANGE %.1f km  •  RELATIVE SPEED %.1f m/s  •  %s" % [float(station_status.get("distance", 0.0)) / 100.0, float(station_status.get("relative_speed", 0.0)) * 10.0, "DOCKED" if bool(station_status.get("docked", false)) else ("DOCKING WINDOW" if bool(station_status.get("can_dock", false)) else "APPROACH REQUIRED")]
					if is_instance_valid(docking_button):
						docking_button.text = "UNDOCK FROM FRONTIER 01" if bool(station_status.get("docked", false)) else "REQUEST ORBITAL DOCKING"
	)
	window.add_child(telemetry_timer)
	telemetry_timer.start()
	var nav_heading := Label.new()
	nav_heading.text = "NAVIGATION & HELM"
	layout.add_child(nav_heading)
	var nav_row := HBoxContainer.new()
	layout.add_child(nav_row)
	var station_course_button := Button.new()
	station_course_button.text = "AUTOPILOT: INTERCEPT FRONTIER 01"
	station_course_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	station_course_button.pressed.connect(func():
		var accepted := bool(ship.call("engage_orbital_station_autopilot"))
		if is_instance_valid(status_label):
			status_label.text = "Frontier 01 intercept plotted." if accepted else "Station navigation unavailable."
		report.text = String(ship.call("get_status_report"))
	)
	layout.add_child(station_course_button)
	var orbit_button := Button.new()
	orbit_button.text = "AUTOPILOT: ORBIT"
	orbit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orbit_button.pressed.connect(func():
		ship.call("engage_orbit_autopilot")
		report.text = String(ship.call("get_status_report"))
	)
	nav_row.add_child(orbit_button)
	var waypoint_button := Button.new()
	waypoint_button.text = "AUTOPILOT: COURSE"
	waypoint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	waypoint_button.pressed.connect(func():
		var current: Vector3 = ship.call("get_ship_position")
		ship.call("engage_autopilot", current + Vector3(0.0, 0.0, -180.0))
		report.text = String(ship.call("get_status_report"))
	)
	nav_row.add_child(waypoint_button)
	var stop_button := Button.new()
	stop_button.text = "DISENGAGE AUTOPILOT"
	stop_button.pressed.connect(func():
		ship.call("cancel_autopilot")
		report.text = String(ship.call("get_status_report"))
	)
	nav_row.add_child(stop_button)
	var gear_row := HBoxContainer.new()
	layout.add_child(gear_row)
	var gear_button := Button.new()
	gear_button.text = "LANDING GEAR: " + ("DEPLOYED" if bool(ship.get("landing_gear_deployed")) else "RETRACTED")
	gear_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_button.pressed.connect(func():
		var accepted := bool(ship.call("toggle_landing_gear"))
		gear_button.text = "LANDING GEAR: " + ("DEPLOYED" if bool(ship.get("landing_gear_deployed")) else "RETRACTED")
		report.text = String(ship.call("get_status_report"))
		if not accepted and is_instance_valid(status_label):
			status_label.text = "Gear deployment requires low altitude and speed."
	)
	gear_row.add_child(gear_button)
	var shield_button := Button.new()
	shield_button.text = "HEAT SHIELD: " + ("DEPLOYED" if bool(ship.get("thermal_shield_deployed")) else "RETRACTED")
	shield_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_button.pressed.connect(func():
		var desired := not bool(ship.get("thermal_shield_deployed"))
		var accepted := bool(ship.call("set_thermal_shield_deployed", desired))
		shield_button.text = "HEAT SHIELD: " + ("DEPLOYED" if bool(ship.get("thermal_shield_deployed")) else "RETRACTED")
		if not accepted and is_instance_valid(status_label):
			status_label.text = "Heat shield can only deploy during atmospheric flight."
		report.text = String(ship.call("get_status_report"))
	)
	gear_row.add_child(shield_button)
	var cargo_button := Button.new()
	cargo_button.text = "CARGO HOLD"
	cargo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cargo_button.pressed.connect(_open_ship_cargo_menu.bind(ship))
	gear_row.add_child(cargo_button)
	var contract_button := Button.new()
	contract_button.text = "CONTRACT BOARD"
	contract_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contract_button.pressed.connect(_open_contract_board.bind(ship))
	gear_row.add_child(contract_button)
	var manual_heading := Label.new()
	manual_heading.text = "MANUAL FLIGHT  •  HOLD A CONTROL TO APPLY INPUT"
	layout.add_child(manual_heading)
	var control_grid := GridContainer.new()
	control_grid.columns = 3
	layout.add_child(control_grid)
	_add_ship_hold_button(control_grid, ship, "YAW LEFT", "yaw", -1.0)
	_add_ship_hold_button(control_grid, ship, "FORWARD", "forward", 1.0)
	_add_ship_hold_button(control_grid, ship, "YAW RIGHT", "yaw", 1.0)
	_add_ship_hold_button(control_grid, ship, "REVERSE", "forward", -1.0)
	_add_ship_hold_button(control_grid, ship, "BRAKE", "brake", 1.0)
	_add_ship_hold_button(control_grid, ship, "ASCEND", "vertical", 1.0)
	_add_ship_hold_button(control_grid, ship, "DESCEND", "vertical", -1.0)
	_add_ship_hold_button(control_grid, ship, "PITCH UP", "pitch", -1.0)
	_add_ship_hold_button(control_grid, ship, "PITCH DOWN", "pitch", 1.0)
	_add_ship_hold_button(control_grid, ship, "ROLL LEFT", "roll", -1.0)
	_add_ship_hold_button(control_grid, ship, "ROLL RIGHT", "roll", 1.0)
	var systems_heading := Label.new()
	systems_heading.text = "FUNCTIONAL COMMAND STATIONS"
	layout.add_child(systems_heading)
	var station_grid := GridContainer.new()
	station_grid.columns = 2
	layout.add_child(station_grid)
	var engine_button := Button.new()
	engine_button.text = "ENGINEERING: TOGGLE MAIN DRIVE"
	engine_button.pressed.connect(func():
		ship.call("toggle_engine")
		report.text = String(ship.call("get_status_report"))
	)
	station_grid.add_child(engine_button)
	var refuel_button := Button.new()
	refuel_button.text = "ENGINEERING / FRONTIER 01: REFUEL +50,000 KG  •  50 CR"
	refuel_button.pressed.connect(func():
		var success := bool(main_node.call("purchase_ship_fuel", 50000.0)) if is_instance_valid(main_node) else false
		var result := "Refueling completed." if success else "Refuel blocked: visit engineering, check fuel capacity and credits."
		report.text = result + "\n\n" + String(ship.call("get_status_report"))
		if is_instance_valid(status_label):
			status_label.text = result
	)
	station_grid.add_child(refuel_button)
	var repair_button := Button.new()
	repair_button.text = "ENGINEERING / FRONTIER 01: REPAIR +10% HULL  •  50 CR"
	repair_button.pressed.connect(func():
		var success := bool(main_node.call("purchase_hull_repair", 10.0)) if is_instance_valid(main_node) else false
		var result := "Hull repair completed." if success else "Repair blocked: visit engineering, check hull condition and credits."
		report.text = result + "\n\n" + String(ship.call("get_status_report"))
		if is_instance_valid(status_label):
			status_label.text = result
	)
	station_grid.add_child(repair_button)
	var life_button := Button.new()
	life_button.text = "LIFE SUPPORT: TOGGLE"
	life_button.pressed.connect(func():
		ship.call("toggle_life_support")
		report.text = String(ship.call("get_status_report"))
	)
	station_grid.add_child(life_button)
	var medical_button := Button.new()
	medical_button.text = "MEDICAL: CREW DIAGNOSTICS"
	medical_button.pressed.connect(func():
		science_readout.text = String(ship.call("medical_diagnostics"))
	)
	station_grid.add_child(medical_button)
	var science_button := Button.new()
	science_button.text = "SCIENCE: PLANETARY SURVEY SCAN"
	science_button.pressed.connect(func():
		var survey_report := String(main_node.call("scan_planetary_surface", 180.0)) if is_instance_valid(main_node) else "Planetary scanner unavailable."
		science_readout.text = survey_report
		report.text = String(ship.call("scan_environment")) + "\n\n" + String(ship.call("get_status_report"))
	)
	station_grid.add_child(science_button)
	for upgrade_id in ["engine", "hull", "sensors", "cargo"]:
		var upgrade_button := Button.new()
		upgrade_button.text = "FABRICATOR: UPGRADE " + upgrade_id.to_upper()
		upgrade_button.pressed.connect(func():
			var result := String(ship.call("upgrade_system", upgrade_id))
			report.text = result + "\n\n" + String(ship.call("get_status_report"))
			if is_instance_valid(status_label):
				status_label.text = result
		)
		station_grid.add_child(upgrade_button)
	var physics_heading := Label.new()
	physics_heading.text = "FLIGHT MODEL: F = m × a  •  a = THRUST / TOTAL MASS"
	layout.add_child(physics_heading)
	var physics_note := Label.new()
	physics_note.text = "The science station estimates gravity, orbital speed, atmospheric density and pressure from the ship's current simulated altitude. The orbital model uses a simplified two-body approximation."
	physics_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(physics_note)
	var refresh_button := Button.new()
	refresh_button.text = "REFRESH TELEMETRY"
	refresh_button.pressed.connect(func():
		report.text = String(ship.call("get_status_report"))
		science_readout.text = String(ship.call("scan_environment"))
	)
	layout.add_child(refresh_button)
	var close_button := Button.new()
	close_button.text = "CLOSE COMMAND CENTER"
	close_button.pressed.connect(func():
		for axis in ["forward", "vertical", "brake", "yaw", "pitch", "roll"]:
			ship.call("set_manual_input", axis, 0.0)
		window.queue_free()
	)
	layout.add_child(close_button)
	window.close_requested.connect(func():
		for axis in ["forward", "vertical", "brake", "yaw", "pitch", "roll"]:
			ship.call("set_manual_input", axis, 0.0)
		window.queue_free()
	)
	add_child(window)
	window.popup_centered()
	call_deferred("_focus_first_window_control", window)


func _open_orbital_station_service(service_id: String, ship: Node) -> void:
	match service_id:
		"market":
			_open_orbital_market(ship)
		"engineering":
			_open_orbital_engineering(ship)
		"missions":
			_open_contract_board(ship)

func _open_orbital_market(ship: Node) -> void:
	if not is_instance_valid(main_node):
		return
	var window := Window.new()
	window.title = "FRONTIER 01  •  TRADE EXCHANGE"
	window.size = Vector2i(560, 500)
	window.min_size = Vector2i(440, 400)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "COMMODITIES MARKET"
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	var wallet := Label.new()
	layout.add_child(wallet)
	var item_picker := OptionButton.new()
	item_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var catalog := ["wood", "stone", "sand", "clay", "soil", "iron_ore", "coal", "gold_ore", "crystal", "copper_ore", "sea_glass", "pearl", "abyssal_crystal", "glow_kelp", "ancient_artifact", "wood_plank", "stone_brick"]
	for item_id in catalog:
		item_picker.add_item(item_id.replace("_", " ").to_upper())
		item_picker.set_item_metadata(item_picker.item_count - 1, item_id)
	layout.add_child(item_picker)
	var amount_picker := SpinBox.new()
	amount_picker.min_value = 1
	amount_picker.max_value = 500
	amount_picker.step = 1
	amount_picker.value = 10
	layout.add_child(amount_picker)
	var quote := Label.new()
	layout.add_child(quote)
	var manifest := Label.new()
	manifest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	manifest.custom_minimum_size = Vector2(0, 100)
	layout.add_child(manifest)
	var refresh := func() -> void:
		wallet.text = "AVAILABLE CREDITS: %d CR" % int(main_node.get("credits"))
		manifest.text = String(ship.call("get_cargo_status_report"))
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var unit_price := int(main_node.call("get_cargo_market_price", item_id))
		quote.text = "UNIT PRICE: %d CR   •   ORDER TOTAL: %d CR" % [unit_price, unit_price * int(amount_picker.value)]
	var action_row := HBoxContainer.new()
	layout.add_child(action_row)
	var buy_button := Button.new()
	buy_button.text = "BUY TO SHIP"
	buy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_button.pressed.connect(func():
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var amount := int(amount_picker.value)
		var cost_paid := int(main_node.call("buy_cargo", item_id, amount))
		if is_instance_valid(status_label):
			status_label.text = "Purchased %s ×%d for %d CR." % [item_id.replace("_", " "), amount, cost_paid] if cost_paid > 0 else "Purchase denied: check credits, hold capacity, and terminal access."
		refresh.call()
	)
	action_row.add_child(buy_button)
	var sell_button := Button.new()
	sell_button.text = "SELL FROM SHIP"
	sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_button.pressed.connect(func():
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var amount := int(amount_picker.value)
		var earned := int(main_node.call("sell_cargo", item_id, amount))
		if is_instance_valid(status_label):
			status_label.text = "Cargo sold for %d credits." % earned if earned > 0 else "Sale denied: selected cargo is not available in the hold."
		refresh.call()
	)
	action_row.add_child(sell_button)
	item_picker.item_selected.connect(func(_index: int): refresh.call())
	amount_picker.value_changed.connect(func(_value: float): refresh.call())
	var close_button := Button.new()
	close_button.text = "CLOSE MARKET"
	close_button.pressed.connect(func(): window.queue_free())
	layout.add_child(close_button)
	refresh.call()
	add_child(window)
	window.popup_centered()

func _open_orbital_engineering(ship: Node) -> void:
	if not is_instance_valid(main_node):
		return
	var window := Window.new()
	window.title = "FRONTIER 01  •  ENGINEERING SERVICES"
	window.size = Vector2i(480, 360)
	window.min_size = Vector2i(400, 300)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "FUEL & HULL SERVICE BAY"
	heading.add_theme_font_size_override("font_size", 21)
	layout.add_child(heading)
	var readout := Label.new()
	readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(readout)
	var refresh := func() -> void:
		readout.text = "FUEL: %.0f / 750,000 KG\nHULL INTEGRITY: %.0f%%\nCREDITS: %d CR" % [float(ship.get("fuel_kg")), float(ship.get("hull_integrity")), int(main_node.get("credits"))]
	var fuel_button := Button.new()
	fuel_button.text = "REFUEL +50,000 KG  •  50 CR"
	fuel_button.pressed.connect(func():
		var success := bool(main_node.call("purchase_ship_fuel", 50000.0))
		if is_instance_valid(status_label):
			status_label.text = "Fuel transfer complete." if success else "Refuel unavailable: check credits and tank capacity."
		refresh.call()
	)
	layout.add_child(fuel_button)
	var repair_button := Button.new()
	repair_button.text = "REPAIR +10% HULL  •  50 CR"
	repair_button.pressed.connect(func():
		var success := bool(main_node.call("purchase_hull_repair", 10.0))
		if is_instance_valid(status_label):
			status_label.text = "Hull repair complete." if success else "Repair unavailable: check credits and hull integrity."
		refresh.call()
	)
	layout.add_child(repair_button)
	var close_button := Button.new()
	close_button.text = "CLOSE ENGINEERING"
	close_button.pressed.connect(func(): window.queue_free())
	layout.add_child(close_button)
	refresh.call()
	add_child(window)
	window.popup_centered()

func _open_contract_board(ship: Node) -> void:
	if not is_instance_valid(main_node):
		return
	var window := Window.new()
	window.title = "TERRA EXPLORER  •  CONTRACT EXCHANGE"
	window.size = Vector2i(620, 520)
	window.min_size = Vector2i(500, 420)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "MISSION BOARD  /  RESOURCE DELIVERY"
	heading.add_theme_font_size_override("font_size", 21)
	layout.add_child(heading)
	var wallet := Label.new()
	wallet.add_theme_font_size_override("font_size", 18)
	layout.add_child(wallet)
	var note := Label.new()
	note.text = "Accept a contract, survey and mine the required deposit, then load the shipment and deliver it at the cargo terminal."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(note)
	var rows: Array[Dictionary] = []
	var refresh := func() -> void:
		wallet.text = "AVAILABLE CREDITS: %s CR" % str(int(main_node.get("credits")))
		var board: Array = main_node.call("get_contract_board")
		for row in rows:
			var contract: Dictionary = row.get("contract", {})
			var button: Button = row.get("button")
			var id := String(contract.get("id", ""))
			var current: Dictionary = {}
			for item in board:
				if String(item.get("id", "")) == id:
					current = item
					break
			if bool(current.get("completed", false)):
				button.text = "COMPLETED"
				button.disabled = true
			elif bool(current.get("active", false)):
				button.text = "DELIVER SHIPMENT"
				button.disabled = false
			elif not bool(current.get("available", true)):
				button.text = "VISIT FRONTIER 01"
				button.disabled = true
			else:
				button.text = "ACCEPT CONTRACT"
				button.disabled = false
	for contract in main_node.call("get_contract_board"):
		var row := HBoxContainer.new()
		layout.add_child(row)
		var details := Label.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.text = "%s  •  %s\nREWARD: %d CR" % [String(contract.get("title", "")), String(contract.get("description", "")), int(contract.get("reward", 0))]
		row.add_child(details)
		var action := Button.new()
		action.custom_minimum_size = Vector2(150, 48)
		var contract_id := String(contract.get("id", ""))
		action.disabled = not bool(contract.get("available", true))
		if action.disabled:
			action.text = "VISIT FRONTIER 01"
		action.pressed.connect(func():
			var current_board: Array = main_node.call("get_contract_board")
			var is_active := false
			for item in current_board:
				if String(item.get("id", "")) == contract_id:
					is_active = bool(item.get("active", false))
					break
			var success := bool(main_node.call("deliver_contract", contract_id)) if is_active else bool(main_node.call("accept_contract", contract_id))
			if is_instance_valid(status_label):
				status_label.text = "Shipment delivered. Credits transferred." if success and is_active else ("Contract accepted. Start gathering the requested resources." if success else "Cannot complete that action. Check cargo, contract status, and terminal access.")
			refresh.call()
		)
		row.add_child(action)
		rows.append({"contract": contract, "button": action})
	var close_button := Button.new()
	close_button.text = "CLOSE MISSION BOARD"
	close_button.pressed.connect(func(): window.queue_free())
	layout.add_child(close_button)
	refresh.call()
	add_child(window)
	window.popup_centered()

func _open_ship_cargo_menu(ship: Node) -> void:
	var survival_node := player.get_node_or_null("SurvivalController") if is_instance_valid(player) else null
	if not is_instance_valid(survival_node):
		return
	var window := Window.new()
	window.title = "TERRA EXPLORER  •  CARGO HOLD"
	window.size = Vector2i(560, 500)
	window.min_size = Vector2i(440, 380)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "CARGO MANIFEST  /  TRANSFER"
	heading.add_theme_font_size_override("font_size", 20)
	layout.add_child(heading)
	var manifest := Label.new()
	manifest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	manifest.custom_minimum_size = Vector2(0, 150)
	layout.add_child(manifest)
	var item_picker := OptionButton.new()
	item_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inventory: Dictionary = survival_node.get("inventory")
	var cargo_items := ["wood", "stone", "sand", "clay", "soil", "iron_ore", "coal", "gold_ore", "crystal", "copper_ore", "sea_glass", "pearl", "abyssal_crystal", "glow_kelp", "ancient_artifact", "wood_plank", "stone_brick"]
	for item_id in cargo_items:
		item_picker.add_item(String(item_id).replace("_", " ").to_upper())
		item_picker.set_item_metadata(item_picker.item_count - 1, item_id)
	layout.add_child(item_picker)
	var amount := SpinBox.new()
	amount.min_value = 1
	amount.max_value = 9999
	amount.value = 10
	amount.step = 1
	layout.add_child(amount)
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	var refresh_manifest := func() -> void:
		manifest.text = String(ship.call("get_cargo_status_report"))
	var load_button := Button.new()
	load_button.text = "LOAD TO SHIP"
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_button.pressed.connect(func():
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var success := bool(ship.call("transfer_cargo_to_ship", item_id, int(amount.value)))
		if is_instance_valid(status_label):
			status_label.text = "Cargo loaded." if success else "Cargo load blocked. Check inventory and hold capacity."
		refresh_manifest.call()
	)
	actions.add_child(load_button)
	var unload_button := Button.new()
	unload_button.text = "UNLOAD TO BACKPACK"
	unload_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unload_button.pressed.connect(func():
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var success := bool(ship.call("transfer_cargo_to_player", item_id, int(amount.value)))
		if is_instance_valid(status_label):
			status_label.text = "Cargo unloaded." if success else "Cargo unload blocked. Check the manifest."
		refresh_manifest.call()
	)
	actions.add_child(unload_button)
	var sell_button := Button.new()
	sell_button.text = "SELL CARGO"
	sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_button.pressed.connect(func():
		if not is_instance_valid(main_node):
			return
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var payout := int(main_node.call("sell_cargo", item_id, int(amount.value)))
		if is_instance_valid(status_label):
			status_label.text = "Sold cargo for %d CR." % payout if payout > 0 else "Sale blocked. Stand at the cargo terminal and check the manifest."
		refresh_manifest.call()
	)
	actions.add_child(sell_button)
	var buy_button := Button.new()
	buy_button.text = "BUY TO SHIP"
	buy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_button.pressed.connect(func():
		if not is_instance_valid(main_node):
			return
		var item_id := String(item_picker.get_item_metadata(item_picker.selected))
		var total_cost := int(main_node.call("buy_cargo", item_id, int(amount.value)))
		if is_instance_valid(status_label):
			status_label.text = "Purchased cargo for %d CR." % total_cost if total_cost > 0 else "Purchase blocked. Check credits, hold capacity, and terminal access."
		refresh_manifest.call()
	)
	actions.add_child(buy_button)
	var close_button := Button.new()
	close_button.text = "CLOSE CARGO HOLD"
	close_button.pressed.connect(func(): window.queue_free())
	layout.add_child(close_button)
	refresh_manifest.call()
	add_child(window)
	window.popup_centered()

func _add_ship_hold_button(parent: GridContainer, ship: Node, title: String, axis: String, value: float) -> void:
	var control := Button.new()
	control.text = title
	control.custom_minimum_size = Vector2(170, 46)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.button_down.connect(Callable(ship, "set_manual_input").bind(axis, value))
	control.button_up.connect(Callable(ship, "set_manual_input").bind(axis, 0.0))
	parent.add_child(control)


func _use_oxygen_capsule() -> void:
	if not is_underwater or not is_instance_valid(survival):
		return
	var items: Dictionary = survival.get("inventory")
	if int(items.get("oxygen_capsule", 0)) < 1:
		if is_instance_valid(status_label):
			status_label.text = "No Oxygen Capsules available. Craft some in your backpack."
		return
	var maximum_oxygen := _get_max_oxygen_seconds()
	if oxygen_remaining >= maximum_oxygen:
		if is_instance_valid(status_label):
			status_label.text = "Oxygen is already full. Save that capsule for your next dive."
		return
	items["oxygen_capsule"] = int(items.get("oxygen_capsule", 0)) - 1
	var previous_oxygen := oxygen_remaining
	oxygen_remaining = minf(oxygen_remaining + 20.0, maximum_oxygen)
	oxygen_depleted_announced = false
	if is_instance_valid(status_label):
		status_label.text = "Oxygen Capsule used. Restored %.0f seconds." % (oxygen_remaining - previous_oxygen)
	survival.emit_signal("inventory_changed", items, "Oxygen Capsule used.")


func _process(delta: float) -> void:
	time_refresh_elapsed += delta
	if time_refresh_elapsed >= 1.0:
		time_refresh_elapsed = 0.0
		_update_world_time_label()
	if not player:
		return
	var ship_for_prompt: Node = main_node.get("ship_system") if is_instance_valid(main_node) else null
	nearby_ship_station_id = ""
	nearby_orbital_service_id = ""
	nearby_airlock_prompt = ""
	if is_instance_valid(ship_for_prompt):
		nearby_airlock_prompt = String(ship_for_prompt.call("get_airlock_prompt"))
		var nearby_station: Dictionary = ship_for_prompt.call("get_nearby_station")
		nearby_ship_station_id = String(nearby_station.get("id", ""))
		var orbital_service: Dictionary = ship_for_prompt.call("get_nearby_orbital_service")
		nearby_orbital_service_id = String(orbital_service.get("id", ""))
	if is_instance_valid(camera_button) and is_instance_valid(main_node):
		var camera_mode := String(main_node.call("get_camera_mode"))
		camera_button.text = "1ST" if camera_mode == "FIRST PERSON" else ("SHIP" if camera_mode == "SHIP EXTERIOR" else "3RD")
		camera_button.tooltip_text = camera_mode
	if is_instance_valid(action_button):
		if not nearby_airlock_prompt.is_empty():
			action_button.text = nearby_airlock_prompt
			action_button.tooltip_text = "Operate the sealed EVA airlock"
		elif not nearby_ship_station_id.is_empty():
			action_button.text = "USE CONSOLE"
			action_button.tooltip_text = String((ship_for_prompt.call("get_nearby_station")).get("title", "Ship station"))
		elif not nearby_orbital_service_id.is_empty():
			var orbital_service: Dictionary = ship_for_prompt.call("get_nearby_orbital_service")
			action_button.text = "OPEN " + nearby_orbital_service_id.to_upper()
			action_button.tooltip_text = String(orbital_service.get("title", "Frontier 01 service"))
		else:
			action_button.text = "USE TOOL"
			action_button.tooltip_text = "Use equipped tool"
	is_underwater = player.global_position.y < WATER_SURFACE_LEVEL + 0.25
	if is_underwater:
		oxygen_remaining = maxf(oxygen_remaining - delta, 0.0)
	else:
		oxygen_remaining = minf(oxygen_remaining + _get_oxygen_recovery_rate() * delta, _get_max_oxygen_seconds())
		oxygen_depleted_announced = false
	if is_instance_valid(eva_oxygen_label) and is_instance_valid(ship_for_prompt):
		var inside_ship := bool(ship_for_prompt.call("is_player_inside_ship"))
		var eva_oxygen := float(ship_for_prompt.call("get_eva_oxygen_percent"))
		eva_oxygen_label.visible = not inside_ship
		eva_oxygen_meter.visible = not inside_ship
		eva_oxygen_label.text = "EVA SUIT O₂  •  %.0f%%" % eva_oxygen
		eva_oxygen_meter.value = eva_oxygen
		eva_oxygen_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.28) if eva_oxygen <= 20.0 else Color(0.55, 0.92, 1.0))
	if is_instance_valid(underwater_overlay):
		underwater_overlay.visible = is_underwater
		underwater_label.visible = is_underwater
		oxygen_label.visible = is_underwater
		surface_recovery_label.visible = not is_underwater
		oxygen_meter.visible = is_underwater
		oxygen_warning_label.visible = is_underwater and oxygen_remaining <= 15.0
		var inventory_items: Dictionary = survival.get("inventory") if is_instance_valid(survival) else {}
		oxygen_capsule_button.visible = is_underwater and int(inventory_items.get("oxygen_capsule", 0)) > 0
		if oxygen_capsule_button.visible:
			var capsule_count := int(inventory_items.get("oxygen_capsule", 0))
			var oxygen_full := oxygen_remaining >= _get_max_oxygen_seconds()
			oxygen_capsule_button.disabled = oxygen_full
			oxygen_capsule_button.text = "AIR FULL  ×%d" % capsule_count if oxygen_full else "USE OXYGEN CAPSULE  ×%d" % capsule_count
		else:
			oxygen_capsule_button.disabled = false
		depth_label.visible = is_underwater
		pressure_label.visible = is_underwater
		ascent_status_label.visible = is_underwater
		dive_gear_label.visible = is_underwater
		ascend_button.visible = is_underwater
		descend_button.visible = is_underwater
		if not is_underwater:
			dive_vertical_input = 0.0
		if not is_underwater and surface_recovery_label.visible:
			var recovery_rate := _get_oxygen_recovery_rate()
			surface_recovery_label.text = "SURFACE AIR REFILL  +%.0f SEC / SEC" % recovery_rate
		elif not is_underwater:
			surface_recovery_label.text = "AIR SUPPLY FULL"
		if is_underwater:
			var depth := maxf(WATER_SURFACE_LEVEL - player.global_position.y, 0.0)
			underwater_label.text = "UNDERWATER  •  SURFACE %.1f m ABOVE" % depth
			var vertical_speed := player.velocity.y
			if vertical_speed > 0.18:
				ascent_status_label.text = "ASCENDING  ↑  %.1f m/s" % vertical_speed
				ascent_status_label.add_theme_color_override("font_color", Color(0.42, 0.96, 0.78))
			elif vertical_speed < -0.18:
				ascent_status_label.text = "DESCENDING  ↓  %.1f m/s" % absf(vertical_speed)
				ascent_status_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.38))
			else:
				ascent_status_label.text = "HOLDING DEPTH"
				ascent_status_label.add_theme_color_override("font_color", Color(0.72, 0.86, 1.0))
			underwater_overlay.color = Color(0.035, 0.22, 0.34, lerpf(0.08, 0.19, clampf(depth / 18.0, 0.0, 1.0)))
			var depth_zone := "ABYSS" if depth >= 8.0 else ("REEF" if depth >= 4.0 else "SHELF")
			depth_label.text = "DEPTH  %.1f m  •  %s" % [depth, depth_zone]
			var pressure_state := "EXTREME DEPTH — RETURN TO SHALLOWS" if depth >= 18.0 else ("HIGH PRESSURE — DIVE GEAR RECOMMENDED" if depth >= 12.0 else "PRESSURE: NORMAL")
			pressure_label.text = pressure_state
			pressure_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.30) if depth >= 18.0 else (Color(1.0, 0.72, 0.42) if depth >= 12.0 else Color(0.66, 0.88, 0.82)))
			var gear_parts: Array[String] = []
			if _get_relic_count("diving_suit_equipped") > 0:
				gear_parts.append("SUIT")
			if _get_relic_count("abyssal_rebreather_equipped") > 0:
				gear_parts.append("REBREATHER")
			if _get_relic_count("swim_fins_equipped") > 0:
				gear_parts.append("FINS")
			if is_instance_valid(survival) and bool(survival.call("is_abyssal_lantern_active")):
				gear_parts.append("LANTERN")
			if is_instance_valid(survival) and bool(survival.call("is_glow_kelp_flare_active")):
				gear_parts.append("KELP FLARE")
			dive_gear_label.text = "GEAR  " + ("  •  ".join(gear_parts) if not gear_parts.is_empty() else "STANDARD KIT")
			depth_label.add_theme_color_override("font_color", Color(0.78, 0.66, 1.0) if depth_zone == "ABYSS" else Color(0.72, 0.88, 1.0))
			var oxygen_seconds := int(ceil(oxygen_remaining))
			var oxygen_max := int(_get_max_oxygen_seconds())
			oxygen_label.text = "OXYGEN  %02d:%02d / %02d:%02d" % [int(oxygen_seconds / 60), oxygen_seconds % 60, int(oxygen_max / 60), oxygen_max % 60]
			oxygen_meter.value = clampf(oxygen_remaining / maxf(_get_max_oxygen_seconds(), 0.01), 0.0, 1.0)
			var meter_color := Color(1.0, 0.24, 0.18) if oxygen_remaining <= 8.0 else (Color(1.0, 0.64, 0.24) if oxygen_remaining <= 15.0 else Color(0.22, 0.82, 0.94))
			var meter_fill := oxygen_meter.get_theme_stylebox("fill") as StyleBoxFlat
			if meter_fill:
				meter_fill.bg_color = meter_color
			oxygen_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.30) if oxygen_remaining <= 8.0 else Color(0.72, 0.94, 1.0))
			if oxygen_remaining <= 0.0:
				oxygen_warning_label.text = "OXYGEN DEPLETED — ASCEND NOW"
				oxygen_warning_label.add_theme_color_override("font_color", Color(1.0, 0.24, 0.18))
			elif oxygen_remaining <= 8.0:
				oxygen_warning_label.text = "CRITICAL OXYGEN — ASCEND NOW"
				oxygen_warning_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.22))
			else:
				oxygen_warning_label.text = "LOW OXYGEN — RETURN TO SURFACE"
				oxygen_warning_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.30))
			if oxygen_remaining <= 0.0 and not oxygen_depleted_announced:
				oxygen_depleted_announced = true
				if is_instance_valid(status_label):
					status_label.text = "Oxygen depleted! Emergency ascent assist activated."
	var keys := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
	var controller_movement := _update_controller_input(delta)
	var menu_open := _close_topmost_menu(false)
	var input_vector := Vector2.ZERO if menu_open else (controller_movement if controller_movement.length() > 0.1 else (keys if keys.length() > 0.1 else joystick_value))
	if menu_open:
		dive_vertical_input = 0.0
		look_delta = Vector2.ZERO
	var radial_gravity := player.get_node_or_null("PlanetGravity")
	var ship_node: Node = main_node.get("ship_system") if is_instance_valid(main_node) else null
	var player_inside_ship := is_instance_valid(ship_node) and bool(ship_node.call("is_player_inside_ship"))
	if is_instance_valid(radial_gravity):
		radial_gravity.call("set_enabled", not player_inside_ship)
	var use_radial_gravity := is_instance_valid(radial_gravity) and bool(radial_gravity.call("is_active")) and not is_underwater
	if use_radial_gravity:
		radial_gravity.call("prepare_character")
	var direction := (player.global_transform.basis.x * input_vector.x + player.global_transform.basis.z * input_vector.y).normalized()
	if is_underwater:
		var swim_speed := 4.2 if _get_relic_count("swim_fins_equipped") > 0 else 2.8
		var swim_acceleration := 4.0 if _get_relic_count("swim_fins_equipped") > 0 else 3.2
		player.velocity.x = move_toward(player.velocity.x, direction.x * swim_speed, swim_acceleration * delta)
		player.velocity.z = move_toward(player.velocity.z, direction.z * swim_speed, swim_acceleration * delta)
		var target_vertical_speed := dive_vertical_input * 3.0 if absf(dive_vertical_input) > 0.1 else -0.15
		player.velocity.y = move_toward(player.velocity.y, target_vertical_speed, 5.0 * delta)
		if oxygen_remaining <= 0.0:
			player.velocity.y = maxf(player.velocity.y, 3.4 if _has_stone_tablet() else 2.4)
	elif use_radial_gravity:
		radial_gravity.call("move_character", input_vector, delta)
	else:
		if player.is_on_floor():
			player.velocity.x = direction.x * 5.0
			player.velocity.z = direction.z * 5.0
		else:
			player.velocity.x = move_toward(player.velocity.x, direction.x * 5.0, 0.12)
			player.velocity.z = move_toward(player.velocity.z, direction.z * 5.0, 0.12)
		if not player.is_on_floor():
			player.velocity.y -= 9.8 * delta
		player.move_and_slide()

	if look_delta.length() > 0.0:
		player.rotate_y(-look_delta.x * look_sensitivity)
		var pivot: Node3D = player.get_node("CameraPivot")
		pivot.rotation.x = clampf(pivot.rotation.x - look_delta.y * look_sensitivity, -1.1, 0.7)
		look_delta = Vector2.ZERO
