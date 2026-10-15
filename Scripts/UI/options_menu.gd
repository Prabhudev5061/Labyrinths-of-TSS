class_name OptionsMenu
extends Control

signal closed

@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var music_label: Label = %MusicValueLabel
@onready var sfx_label: Label = %SFXValueLabel
@onready var back_button: Button = %BackButton


func _ready() -> void:
	# Load current volumes from Settings autoload
	var music_val = Settings.music_volume if Engine.has_singleton("Settings") or "Settings" in get_tree().root else 1.0
	if has_node("/root/Settings"):
		music_val = get_node("/root/Settings").music_volume
	
	var sfx_val = 1.0
	if has_node("/root/Settings"):
		sfx_val = get_node("/root/Settings").sfx_volume
	
	if music_slider:
		music_slider.value = music_val
		music_slider.value_changed.connect(_on_music_value_changed)
		music_slider.drag_ended.connect(_on_music_drag_ended)
	
	if sfx_slider:
		sfx_slider.value = sfx_val
		sfx_slider.value_changed.connect(_on_sfx_value_changed)
		sfx_slider.drag_ended.connect(_on_sfx_drag_ended)
	
	_update_labels()
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
		# Start focus on music slider or back button
		if music_slider:
			music_slider.call_deferred("grab_focus")
		else:
			back_button.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _on_music_value_changed(val: float) -> void:
	if has_node("/root/Settings"):
		get_node("/root/Settings").set_music_volume(val)
	_update_labels()


func _on_music_drag_ended(value_changed: bool) -> void:
	if value_changed:
		# AUDIO HOOK: play preview audio blip on music adjustment
		pass


func _on_sfx_value_changed(val: float) -> void:
	if has_node("/root/Settings"):
		get_node("/root/Settings").set_sfx_volume(val)
	_update_labels()


func _on_sfx_drag_ended(value_changed: bool) -> void:
	if value_changed:
		# AUDIO HOOK: play preview audio blip when sfx slider released
		# SoundManager.play_sfx("sfx_test_blip")
		pass


func _update_labels() -> void:
	if music_label and music_slider:
		var pct = int(round(music_slider.value * 100.0))
		music_label.text = str(pct) + "%" if pct > 0 else "Mute"
	if sfx_label and sfx_slider:
		var pct = int(round(sfx_slider.value * 100.0))
		sfx_label.text = str(pct) + "%" if pct > 0 else "Mute"


func _on_back_pressed() -> void:
	closed.emit()
	queue_free()
