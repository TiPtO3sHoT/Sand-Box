extends Control

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const PREPARATION_TIMEOUT_SECONDS := 90.0
const PLAYSTYLES := ["Creative", "Survival", "Explorer", "Hardcore"]

var prepared_main_scene: PackedScene
var is_ready := false
var load_elapsed := 0.0
var background: ColorRect
var status_label: Label
var detail_label: Label
var progress_bar: ProgressBar
var continue_button: Button
var menu_column: VBoxContainer
var save_manager: Node
var world_name_input: LineEdit
var playstyle_picker: OptionButton
var create_panel: VBoxContainer
var library_panel: VBoxContainer
var diagnostic_button: Button
var diagnostic_panel: VBoxContainer
var diagnostic_summary: Label
var file_list: VBoxContainer
var startup_file_rows: Dictionary = {}
var startup_files: Array[String] = []
var startup_failure := ""
var startup_phase := "Initializing"

func _ready() -> void:
	# Build a visible screen first; resource loading must never leave a blank viewport.
	_build_home_screen()
	_collect_startup_files()
	var manager_script := load("res://scripts/world_save_manager.gd")
	if manager_script == null:
		_show_preparation_error("World storage script is missing from this installation.")
		return
	save_manager = Node.new()
	save_manager.name = "WorldSaveManager"
	save_manager.set_script(manager_script)
	add_child(save_manager)
	_begin_preparation()

func _build_home_screen() -> void:
	background = ColorRect.new()
	background.color = Color(0.025, 0.045, 0.075, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	# Use viewport-anchored containers instead of a CenterContainer whose child
	# can collapse or be positioned outside the visible phone viewport.
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 12.0
	panel.offset_top = 12.0
	panel.offset_right = -12.0
	panel.offset_bottom = -12.0
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 16.0
	scroll.offset_top = 16.0
	scroll.offset_right = -16.0
	scroll.offset_bottom = -16.0
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	menu_column = VBoxContainer.new()
	menu_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_column.add_theme_constant_override("separation", 12)
	scroll.add_child(menu_column)

	var title := Label.new()
	title.text = "T E R R A"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.78, 0.91, 0.82))
	menu_column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Your ship. Your crew. An entire universe."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.79, 0.84))
	menu_column.add_child(subtitle)

	status_label = Label.new()
	status_label.text = "Starting Terra..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_column.add_child(status_label)

	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0
	progress_bar.max_value = 100
	progress_bar.value = 0
	progress_bar.show_percentage = true
	progress_bar.custom_minimum_size = Vector2(0, 26)
	menu_column.add_child(progress_bar)

	detail_label = Label.new()
	detail_label.text = "Preparing the game world"
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.add_theme_font_size_override("font_size", 14)
	detail_label.add_theme_color_override("font_color", Color(0.72, 0.79, 0.84))
	menu_column.add_child(detail_label)

	var files_heading := Label.new()
	files_heading.text = "STARTUP FILES"
	files_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_column.add_child(files_heading)
	var files_scroll := ScrollContainer.new()
	files_scroll.custom_minimum_size = Vector2(0, 120)
	files_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_column.add_child(files_scroll)
	file_list = VBoxContainer.new()
	file_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	files_scroll.add_child(file_list)

	diagnostic_button = Button.new()
	diagnostic_button.text = "STARTUP DIAGNOSTICS"
	diagnostic_button.custom_minimum_size = Vector2(0, 44)
	diagnostic_button.pressed.connect(_toggle_diagnostics)
	menu_column.add_child(diagnostic_button)

	diagnostic_panel = VBoxContainer.new()
	diagnostic_panel.visible = false
	diagnostic_panel.add_theme_constant_override("separation", 6)
	menu_column.add_child(diagnostic_panel)
	var diagnostic_heading := Label.new()
	diagnostic_heading.text = "STARTUP DIAGNOSTICS"
	diagnostic_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diagnostic_panel.add_child(diagnostic_heading)
	diagnostic_summary = Label.new()
	diagnostic_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagnostic_summary.text = "No startup failure detected."
	diagnostic_panel.add_child(diagnostic_summary)

	continue_button = Button.new()
	continue_button.text = "CONTINUE"
	continue_button.disabled = true
	continue_button.custom_minimum_size = Vector2(0, 52)
	continue_button.pressed.connect(_continue_world)
	menu_column.add_child(continue_button)

	var new_world_button := Button.new()
	new_world_button.text = "NEW WORLD"
	new_world_button.custom_minimum_size = Vector2(0, 48)
	new_world_button.pressed.connect(_toggle_create_panel)
	menu_column.add_child(new_world_button)

	create_panel = VBoxContainer.new()
	create_panel.visible = false
	create_panel.add_theme_constant_override("separation", 8)
	menu_column.add_child(create_panel)

	var world_name_label := Label.new()
	world_name_label.text = "World name"
	create_panel.add_child(world_name_label)
	world_name_input = LineEdit.new()
	world_name_input.placeholder_text = "My New World"
	world_name_input.text = "My New World"
	create_panel.add_child(world_name_input)

	var playstyle_label := Label.new()
	playstyle_label.text = "Choose a playstyle"
	create_panel.add_child(playstyle_label)
	playstyle_picker = OptionButton.new()
	for style in PLAYSTYLES:
		playstyle_picker.add_item(style)
	playstyle_picker.select(2)
	create_panel.add_child(playstyle_picker)

	var create_button := Button.new()
	create_button.text = "GENERATE WORLD"
	create_button.custom_minimum_size = Vector2(0, 48)
	create_button.pressed.connect(_create_world)
	create_panel.add_child(create_button)

	library_panel = VBoxContainer.new()
	library_panel.add_theme_constant_override("separation", 6)
	menu_column.add_child(library_panel)

func _collect_startup_files() -> void:
	startup_files.clear()
	startup_files.append("res://scenes/main.tscn")
	startup_files.append("res://scripts/world_save_manager.gd")
	if ResourceLoader.exists(MAIN_SCENE_PATH):
		for dependency in ResourceLoader.get_dependencies(MAIN_SCENE_PATH):
			var dependency_path := String(dependency).split("::")[0]
			if dependency_path.begins_with("res://") and not startup_files.has(dependency_path):
				startup_files.append(dependency_path)
	for child in file_list.get_children():
		child.queue_free()
	startup_file_rows.clear()
	for path in startup_files:
		var row := Label.new()
		row.text = ("FOUND  " if ResourceLoader.exists(path) else "MISSING  ") + path
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override("font_size", 12)
		file_list.add_child(row)
		startup_file_rows[path] = row

func _set_file_states(state: String) -> void:
	for path in startup_files:
		var row: Label = startup_file_rows.get(path)
		if is_instance_valid(row):
			var exists := ResourceLoader.exists(path)
			var file_state := state if exists else "MISSING"
			row.text = "%s  %s" % [file_state, path]

func _toggle_diagnostics() -> void:
	diagnostic_panel.visible = not diagnostic_panel.visible
	if diagnostic_panel.visible:
		diagnostic_summary.text = _build_diagnostic_report()

func _build_diagnostic_report() -> String:
	var version := Engine.get_version_info()
	var report := "Status: %s\nPhase: %s\nElapsed: %.1f seconds\nEngine: Godot %s\nPlatform: %s\nMain scene: %s\nFailure: %s" % [("FAILED" if not startup_failure.is_empty() else ("READY" if is_ready else "LOADING")), startup_phase, load_elapsed, String(version.get("string", "unknown")), OS.get_name(), MAIN_SCENE_PATH, (startup_failure if not startup_failure.is_empty() else "None recorded")]
	return report

func _begin_preparation() -> void:
	startup_phase = "Requesting main scene"
	status_label.text = "Preparing Terra..."
	detail_label.text = "Loading the game scene and its required resources."
	_set_file_states("QUEUED")
	var request_error := ResourceLoader.load_threaded_request(MAIN_SCENE_PATH, "PackedScene", true)
	if request_error != OK:
		_show_preparation_error("Could not start loading the game scene (error %d)." % request_error)

func _process(delta: float) -> void:
	if is_ready or prepared_main_scene != null or current_error_visible():
		return
	load_elapsed += delta
	if load_elapsed >= PREPARATION_TIMEOUT_SECONDS:
		_show_preparation_error("The game scene did not finish loading within 90 seconds. Close Terra and report this message.")
		return
	var progress: Array = []
	var load_status := ResourceLoader.load_threaded_get_status(MAIN_SCENE_PATH, progress)
	startup_phase = "Loading %s (Godot status %d)" % [MAIN_SCENE_PATH, load_status]
	status_label.text = "Loading Terra — %.1f seconds" % load_elapsed
	detail_label.text = "Currently loading: " + MAIN_SCENE_PATH
	if diagnostic_panel.visible:
		diagnostic_summary.text = _build_diagnostic_report()
	if not progress.is_empty():
		progress_bar.value = clampf(float(progress[0]) * 100.0, 0.0, 99.0)
	else:
		detail_label.text = "Godot is loading the scene; exact percentage is not available yet."
	if load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if load_status == ResourceLoader.THREAD_LOAD_FAILED or load_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_show_preparation_error("Godot could not load scenes/main.tscn. The installed game files may be incomplete.")
		return
	if load_status == ResourceLoader.THREAD_LOAD_LOADED:
		var loaded: Resource = ResourceLoader.load_threaded_get(MAIN_SCENE_PATH)
		prepared_main_scene = loaded as PackedScene
		if prepared_main_scene == null:
			_show_preparation_error("The game scene loaded, but it is not a valid playable scene.")
			return
		_set_file_states("LOADED WITH SCENE")
		_finish_preparation()

func current_error_visible() -> bool:
	return is_instance_valid(detail_label) and detail_label.text.begins_with("STARTUP ERROR:")

func _finish_preparation() -> void:
	startup_phase = "Startup complete"
	is_ready = true
	progress_bar.value = 100
	status_label.text = "Terra is ready. Choose a world to begin."
	detail_label.text = "Game scene and its dependencies loaded. Your worlds are stored on this device."
	if diagnostic_panel.visible:
		diagnostic_summary.text = _build_diagnostic_report()
	_refresh_world_menu()

func _show_preparation_error(message: String) -> void:
	startup_failure = message
	startup_phase = "Startup failed"
	_set_file_states("NOT LOADED")
	status_label.text = "Terra could not finish starting."
	detail_label.text = "STARTUP ERROR: " + message
	progress_bar.value = 0
	continue_button.disabled = true
	diagnostic_panel.visible = true
	diagnostic_summary.text = _build_diagnostic_report()
	diagnostic_button.text = "STARTUP DIAGNOSTICS — FAILURE DETAILS"

func _refresh_world_menu() -> void:
	if not is_instance_valid(save_manager):
		continue_button.disabled = true
		detail_label.text = "STARTUP ERROR: World storage could not be initialized."
		return
	var worlds: Array = save_manager.call("list_worlds")
	continue_button.disabled = worlds.is_empty() or not is_ready
	for child in library_panel.get_children():
		child.queue_free()
	if worlds.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No worlds yet. Create your first world to start playing."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		library_panel.add_child(empty_label)
	else:
		var heading := Label.new()
		heading.text = "WORLD LIBRARY"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		library_panel.add_child(heading)
		for entry in worlds:
			if not entry is Dictionary:
				continue
			var world_id := String(entry.get("id", ""))
			var world_label := "%s  ·  %s" % [String(entry.get("name", world_id)), String(entry.get("playstyle", "Explorer"))]
			var world_button := Button.new()
			world_button.text = world_label
			world_button.custom_minimum_size = Vector2(0, 42)
			world_button.pressed.connect(_select_library_world.bind(world_id))
			library_panel.add_child(world_button)

func _toggle_create_panel() -> void:
	if is_ready:
		create_panel.visible = not create_panel.visible

func _create_world() -> void:
	if not is_ready or not is_instance_valid(save_manager):
		return
	var clean_name := world_name_input.text.strip_edges()
	if clean_name.is_empty():
		clean_name = "My New World"
	var selected_index := clampi(playstyle_picker.selected, 0, PLAYSTYLES.size() - 1)
	var selected_style: String = String(PLAYSTYLES[selected_index])
	var new_id := String(save_manager.call("create_world", clean_name, randi(), selected_style))
	if new_id.is_empty():
		status_label.text = "World creation failed."
		var storage_error := String(save_manager.call("get_last_storage_error")) if save_manager.has_method("get_last_storage_error") else ""
		detail_label.text = "Terra could not write the world file. " + (storage_error if not storage_error.is_empty() else "The save operation returned no world ID. Existing worlds were left untouched.")
		_refresh_world_menu()
		return
	# The world file is the durable game data. If Android refuses the separate
	# active-world pointer, keep the newly saved world and let startup recovery
	# discover it from the library instead of trapping the player on the menu.
	if not bool(save_manager.call("set_active_world", new_id)):
		var pointer_error := String(save_manager.call("get_last_storage_error")) if save_manager.has_method("get_last_storage_error") else ""
		push_warning("Terra created the world but could not update the active pointer: " + pointer_error)
		status_label.text = "World saved. Repairing world selection..."
		_refresh_world_menu()
	_launch_game("Generating " + clean_name + " (" + selected_style + ")...")

func _continue_world() -> void:
	if not is_ready or not is_instance_valid(save_manager):
		return
	var active_id := String(save_manager.call("get_active_world_id"))
	if active_id.is_empty():
		status_label.text = "No saved world is available."
		detail_label.text = "Create a new world to begin."
		_refresh_world_menu()
		return
	_launch_game("Loading your saved world...")

func _select_library_world(world_id: String) -> void:
	if not is_ready or not is_instance_valid(save_manager):
		return
	if not bool(save_manager.call("set_active_world", world_id)):
		status_label.text = "Could not select that world."
		detail_label.text = "The save may be damaged or unavailable."
		return
	_launch_game("Loading selected world...")

func _launch_game(message: String) -> void:
	if not is_ready or prepared_main_scene == null:
		return
	continue_button.disabled = true
	status_label.text = message
	detail_label.text = "Starting the world..."
	var error := get_tree().change_scene_to_packed(prepared_main_scene)
	if error != OK:
		status_label.text = "Terra could not open the game world."
		detail_label.text = "STARTUP ERROR: Scene transition failed (error %d)." % error
		_refresh_world_menu()
