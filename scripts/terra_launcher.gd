extends Control

const PREPARE_RESOURCES := [
	"res://scripts/main.gd",
	"res://scripts/world_save_manager.gd",
	"res://scripts/world_streamer.gd",
	"res://scripts/ship_system.gd",
	"res://scripts/survival_controller.gd",
	"res://scripts/mobile_hud.gd",
	"res://scenes/main.tscn"
]
const PLAYSTYLES := ["Creative", "Survival", "Explorer", "Hardcore"]

var current_index := 0
var current_path := ""
var prepared_main_scene: PackedScene
var is_ready := false
var background: ColorRect
var status_label: Label
var detail_label: Label
var progress_bar: ProgressBar
var start_button: Button
var menu_column: VBoxContainer
var save_manager: Node
var world_name_input: LineEdit
var playstyle_picker: OptionButton
var create_panel: VBoxContainer
var library_panel: VBoxContainer

func _ready() -> void:
	var manager_script := load("res://scripts/world_save_manager.gd")
	if manager_script != null:
		save_manager = Node.new()
		save_manager.name = "WorldSaveManager"
		save_manager.set_script(manager_script)
		add_child(save_manager)
	_build_home_screen()
	_begin_preparation()

func _build_home_screen() -> void:
	background = ColorRect.new()
	background.color = Color(0.025, 0.045, 0.075, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(720.0, get_viewport_rect().size.x - 40.0), 360.0)
	center.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, minf(620.0, get_viewport_rect().size.y - 48.0))
	panel.add_child(scroll)
	menu_column = VBoxContainer.new()
	menu_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_column.add_theme_constant_override("separation", 12)
	scroll.add_child(menu_column)

	var title := Label.new()
	title.text = "T E R R A"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.78, 0.91, 0.82))
	menu_column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A world waiting to be explored"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.79, 0.84))
	menu_column.add_child(subtitle)

	status_label = Label.new()
	status_label.text = "Preparing Terra for the first launch..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_column.add_child(status_label)

	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0
	progress_bar.max_value = PREPARE_RESOURCES.size()
	progress_bar.value = 0
	progress_bar.show_percentage = true
	progress_bar.custom_minimum_size = Vector2(0, 26)
	menu_column.add_child(progress_bar)

	detail_label = Label.new()
	detail_label.text = "Checking game files"
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.add_theme_font_size_override("font_size", 14)
	detail_label.add_theme_color_override("font_color", Color(0.62, 0.70, 0.76))
	menu_column.add_child(detail_label)

	start_button = Button.new()
	start_button.text = "CONTINUE"
	start_button.disabled = true
	start_button.custom_minimum_size = Vector2(0, 54)
	start_button.add_theme_font_size_override("font_size", 20)
	start_button.pressed.connect(_continue_world)
	menu_column.add_child(start_button)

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

func _begin_preparation() -> void:
	current_index = 0
	_request_current_resource()

func _request_current_resource() -> void:
	if current_index >= PREPARE_RESOURCES.size():
		_finish_preparation()
		return
	current_path = PREPARE_RESOURCES[current_index]
	detail_label.text = "Preparing: " + current_path.get_file()
	var request_error := ResourceLoader.load_threaded_request(current_path)
	if request_error != OK:
		_show_preparation_error("Could not prepare " + current_path.get_file() + ". Please restart Terra.")

func _process(_delta: float) -> void:
	if is_ready or current_path.is_empty():
		return
	var progress: Array = []
	var load_status := ResourceLoader.load_threaded_get_status(current_path, progress)
	if load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if not progress.is_empty():
			progress_bar.value = current_index + float(progress[0])
		return
	if load_status == ResourceLoader.THREAD_LOAD_FAILED or load_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_show_preparation_error("Terra could not prepare " + current_path.get_file() + ". Please restart the app.")
		return
	if load_status == ResourceLoader.THREAD_LOAD_LOADED:
		var loaded: Resource = ResourceLoader.load_threaded_get(current_path)
		if loaded == null:
			_show_preparation_error("A required game file could not be opened.")
			return
		if current_path == "res://scenes/main.tscn":
			prepared_main_scene = loaded as PackedScene
			if prepared_main_scene == null:
				_show_preparation_error("The main game scene is invalid.")
				return
		current_index += 1
		progress_bar.value = current_index
		current_path = ""
		_request_current_resource()

func _finish_preparation() -> void:
	is_ready = true
	progress_bar.value = progress_bar.max_value
	status_label.text = "Terra is ready. Choose a world to begin."
	detail_label.text = "Game files checked. Your worlds are stored on this device."
	_refresh_world_menu()

func _show_preparation_error(message: String) -> void:
	current_path = ""
	status_label.text = "Preparation could not finish."
	detail_label.text = message
	start_button.disabled = true

func _refresh_world_menu() -> void:
	if not is_instance_valid(save_manager):
		start_button.disabled = true
		detail_label.text = "World storage could not be initialized."
		return
	var worlds: Array = save_manager.call("list_worlds")
	start_button.disabled = worlds.is_empty() or not is_ready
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
	create_panel.visible = not create_panel.visible

func _create_world() -> void:
	if not is_ready or not is_instance_valid(save_manager):
		return
	var clean_name := world_name_input.text.strip_edges()
	if clean_name.is_empty():
		clean_name = "My New World"
	var selected_style := PLAYSTYLES[playstyle_picker.selected]
	var new_id := String(save_manager.call("create_world", clean_name, randi(), selected_style))
	if new_id.is_empty() or not bool(save_manager.call("set_active_world", new_id)):
		status_label.text = "World creation failed."
		detail_label.text = "Terra could not save this world. Your existing worlds were left untouched."
		return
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
	start_button.disabled = true
	status_label.text = message
	detail_label.text = "Building the world may take a little while on this device."
	var error := get_tree().change_scene_to_packed(prepared_main_scene)
	if error != OK:
		status_label.text = "Terra could not open the game world."
		detail_label.text = "Please close and reopen the app."
		_refresh_world_menu()
