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

var current_index := 0
var current_path := ""
var prepared_main_scene: PackedScene
var is_ready := false
var background: ColorRect
var status_label: Label
var detail_label: Label
var progress_bar: ProgressBar
var start_button: Button

func _ready() -> void:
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
	panel.custom_minimum_size = Vector2( minf(720.0, get_viewport_rect().size.x - 40.0), 360.0)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	panel.add_child(column)

	var title := Label.new()
	title.text = "T E R R A"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.78, 0.91, 0.82))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A world waiting to be explored"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.79, 0.84))
	column.add_child(subtitle)

	status_label = Label.new()
	status_label.text = "Preparing Terra for the first launch..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0
	progress_bar.max_value = PREPARE_RESOURCES.size()
	progress_bar.value = 0
	progress_bar.show_percentage = true
	progress_bar.custom_minimum_size = Vector2(0, 26)
	column.add_child(progress_bar)

	detail_label = Label.new()
	detail_label.text = "Checking game files"
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.add_theme_font_size_override("font_size", 14)
	detail_label.add_theme_color_override("font_color", Color(0.62, 0.70, 0.76))
	column.add_child(detail_label)

	start_button = Button.new()
	start_button.text = "START"
	start_button.disabled = true
	start_button.custom_minimum_size = Vector2(0, 58)
	start_button.add_theme_font_size_override("font_size", 22)
	start_button.pressed.connect(_start_game)
	column.add_child(start_button)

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
		return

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
	status_label.text = "Terra is ready."
	detail_label.text = "Game files checked and main scene prepared."
	start_button.disabled = false
	start_button.text = "START EXPLORING"

func _show_preparation_error(message: String) -> void:
	current_path = ""
	status_label.text = "Preparation could not finish."
	detail_label.text = message
	start_button.disabled = true

func _start_game() -> void:
	if not is_ready or prepared_main_scene == null:
		return
	start_button.disabled = true
	status_label.text = "Launching your world..."
	detail_label.text = "Building the world may take a little while on this device."
	var error := get_tree().change_scene_to_packed(prepared_main_scene)
	if error != OK:
		status_label.text = "Terra could not open the game world."
		detail_label.text = "Please close and reopen the app."
		start_button.disabled = false
