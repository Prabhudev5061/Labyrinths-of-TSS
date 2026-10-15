class_name MainMenu
extends Control

@export var ui_animations_enabled: bool = true
@export_file("*.tscn") var first_level_scene: String = "res://Scenes/Test_Level.tscn"
@export_file("*.tscn") var options_menu_scene: String = "res://Scenes/UI/OptionsMenu.tscn"

var new_game_button: Button
var options_button: Button
var quit_button: Button

var _options_overlay: Control = null
var _entrance_tween: Tween
var _float_tween: Tween
var _orig_plaque_y: float = 36.0
var _orig_container_y: float = 107.0

@onready var logo_plaque: TextureRect = $LogoPlaque
@onready var button_container: VBoxContainer = $ButtonContainer


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	
	new_game_button = get_node_or_null("%NewGameButton") as Button
	if new_game_button == null:
		new_game_button = find_child("NewGameButton", true, false) as Button
		
	options_button = get_node_or_null("%OptionsButton") as Button
	if options_button == null:
		options_button = find_child("OptionsButton", true, false) as Button
		
	quit_button = get_node_or_null("%QuitButton") as Button
	if quit_button == null:
		quit_button = find_child("QuitButton", true, false) as Button
	
	if new_game_button:
		new_game_button.pressed.connect(_on_new_game_pressed)
		new_game_button.call_deferred("grab_focus")
	
	if options_button:
		options_button.pressed.connect(_on_options_pressed)
	
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
	
	if logo_plaque:
		_orig_plaque_y = logo_plaque.position.y
	if button_container:
		_orig_container_y = button_container.position.y
	
	if ui_animations_enabled:
		_play_entrance_animations()
	else:
		_force_final_layout_state()
		_start_logo_float()


func _exit_tree() -> void:
	if _entrance_tween and _entrance_tween.is_valid():
		_entrance_tween.kill()
	if _float_tween and _float_tween.is_valid():
		_float_tween.kill()


func _play_entrance_animations() -> void:
	if _entrance_tween and _entrance_tween.is_valid():
		_entrance_tween.kill()
	
	modulate.a = 0.0
	_entrance_tween = create_tween().set_parallel(true)
	_entrance_tween.tween_property(self, "modulate:a", 1.0, 0.25).set_ease(Tween.EASE_OUT)
	
	if logo_plaque:
		logo_plaque.position.y = _orig_plaque_y - 15.0
		logo_plaque.modulate.a = 0.0
		_entrance_tween.tween_property(logo_plaque, "position:y", _orig_plaque_y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_entrance_tween.tween_property(logo_plaque, "modulate:a", 1.0, 0.25)
	
	if button_container:
		button_container.position.y = _orig_container_y + 12.0
		button_container.modulate.a = 0.0
		_entrance_tween.tween_property(button_container, "position:y", _orig_container_y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_entrance_tween.tween_property(button_container, "modulate:a", 1.0, 0.2)
		
		var buttons = button_container.get_children()
		for i in range(buttons.size()):
			var btn = buttons[i]
			if btn is Control:
				btn.modulate.a = 0.0
				var b_tween = create_tween()
				b_tween.tween_interval(0.08 + i * 0.06)
				b_tween.tween_property(btn, "modulate:a", 1.0, 0.2)
	
	_entrance_tween.finished.connect(_on_entrance_finished)
	
	# Failsafe: After 1.5s, explicitly force all buttons to final state
	get_tree().create_timer(1.5).timeout.connect(_on_failsafe_timeout)


func _on_entrance_finished() -> void:
	_force_final_layout_state()
	_start_logo_float()


func _on_failsafe_timeout() -> void:
	_force_final_layout_state()


func _force_final_layout_state() -> void:
	modulate.a = 1.0
	if logo_plaque and (_float_tween == null or not _float_tween.is_valid()):
		logo_plaque.position.y = _orig_plaque_y
		logo_plaque.modulate.a = 1.0
	if button_container:
		button_container.position.y = _orig_container_y
		button_container.modulate.a = 1.0
		for btn in button_container.get_children():
			if btn is Control:
				btn.modulate.a = 1.0
				btn.visible = true
	if new_game_button and is_inside_tree() and not get_viewport().gui_get_focus_owner():
		new_game_button.grab_focus()


func _start_logo_float() -> void:
	if _float_tween and _float_tween.is_valid():
		_float_tween.kill()
	if logo_plaque == null:
		return
	_float_tween = create_tween().set_loops()
	_float_tween.tween_property(logo_plaque, "position:y", _orig_plaque_y - 2.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_float_tween.tween_property(logo_plaque, "position:y", _orig_plaque_y + 2.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_new_game_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().call_deferred("change_scene_to_file", first_level_scene)


func _on_options_pressed() -> void:
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.visible = true
		return
	
	if options_menu_scene != "" and ResourceLoader.exists(options_menu_scene):
		var scene = load(options_menu_scene) as PackedScene
		if scene != null:
			_options_overlay = scene.instantiate() as Control
			add_child(_options_overlay)
			if _options_overlay.has_signal("closed"):
				_options_overlay.connect("closed", _on_options_closed)


func _on_options_closed() -> void:
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.queue_free()
		_options_overlay = null
	if options_button:
		options_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
