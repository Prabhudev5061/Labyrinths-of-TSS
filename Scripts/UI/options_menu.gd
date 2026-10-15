class_name OptionsMenu
extends Control

signal closed

enum BusType { NONE, MUSIC, SFX }

@onready var music_button: Button = %MusicButton
@onready var sfx_button: Button = %SFXButton
@onready var arc_slider: Control = %ArcSlider
@onready var percentage_label: Label = %PercentageLabel
@onready var back_button: Button = %BackButton
@onready var slider_container: Control = $SliderContainer

var _selected_bus: BusType = BusType.MUSIC
var _note_icon: Texture2D
var _speaker_icon: Texture2D


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_load_icons()
	
	if music_button:
		music_button.pressed.connect(func(): _select_bus(BusType.MUSIC))
		music_button.focus_entered.connect(func(): _select_bus(BusType.MUSIC))
		music_button.gui_input.connect(_on_row_gui_input)
		if _note_icon:
			music_button.icon = _note_icon
			music_button.expand_icon = true
	
	if sfx_button:
		sfx_button.pressed.connect(func(): _select_bus(BusType.SFX))
		sfx_button.focus_entered.connect(func(): _select_bus(BusType.SFX))
		sfx_button.gui_input.connect(_on_row_gui_input)
		if _speaker_icon:
			sfx_button.icon = _speaker_icon
			sfx_button.expand_icon = true
	
	if arc_slider:
		arc_slider.value_changed.connect(_on_slider_value_changed)
		arc_slider.drag_ended.connect(_on_slider_drag_ended)
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
		if back_button.has_signal("button_clicked"):
			back_button.connect("button_clicked", _on_back_pressed)
	
	# Select Music by default on open
	_select_bus(BusType.MUSIC)
	if music_button:
		music_button.call_deferred("grab_focus")


func _load_icons() -> void:
	_note_icon = _load_texture("res://Assets/UI/note_icon.png")
	_speaker_icon = _load_texture("res://Assets/UI/speaker_icon.png")


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	var global_p = ProjectSettings.globalize_path(path)
	var img = Image.load_from_file(global_p)
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func _select_bus(bus: BusType) -> void:
	_selected_bus = bus
	
	if slider_container:
		slider_container.visible = (_selected_bus != BusType.NONE)
	
	var cur_val: float = 1.0
	var settings = get_node_or_null("/root/Settings")
	
	if _selected_bus == BusType.MUSIC:
		if settings:
			cur_val = settings.music_volume
		_highlight_button(music_button, true)
		_highlight_button(sfx_button, false)
	elif _selected_bus == BusType.SFX:
		if settings:
			cur_val = settings.sfx_volume
		_highlight_button(music_button, false)
		_highlight_button(sfx_button, true)
	
	if arc_slider:
		arc_slider.value = cur_val
	
	_update_percentage_label(cur_val)


func _highlight_button(btn: Button, active: bool) -> void:
	if btn == null:
		return
	if active:
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.88, 1.0))
		btn.modulate = Color(1.15, 1.15, 1.1, 1.0)
	else:
		btn.add_theme_color_override("font_color", Color(0.85, 0.72, 0.48, 0.9))
		btn.modulate = Color(0.9, 0.9, 0.9, 0.8)


func _on_slider_value_changed(val: float) -> void:
	var settings = get_node_or_null("/root/Settings")
	if _selected_bus == BusType.MUSIC:
		if settings:
			settings.set_music_volume(val)
	elif _selected_bus == BusType.SFX:
		if settings:
			settings.set_sfx_volume(val)
	
	_update_percentage_label(val)


func _on_slider_drag_ended(changed: bool) -> void:
	if changed and _selected_bus == BusType.SFX:
		# sfx_test: Hook for preview sound when Sound FX knob is released
		# SoundManager.play_sfx("test_blip")
		pass


func _update_percentage_label(val: float) -> void:
	if percentage_label == null:
		return
	
	var pct = int(round(val * 100.0))
	var bus_name = "music" if _selected_bus == BusType.MUSIC else "sound fx"
	
	if pct <= 0:
		percentage_label.text = "%s Mute" % bus_name
	else:
		percentage_label.text = "%s %d%%" % [bus_name, pct]


func _on_row_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.is_action_pressed("ui_left") or event.keycode == KEY_LEFT:
			if arc_slider:
				arc_slider.value -= arc_slider.step
				_on_slider_drag_ended(true)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_right") or event.keycode == KEY_RIGHT:
			if arc_slider:
				arc_slider.value += arc_slider.step
				_on_slider_drag_ended(true)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _on_back_pressed() -> void:
	closed.emit()
	queue_free()
