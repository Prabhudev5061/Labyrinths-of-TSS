class_name PauseMenu
extends Control

@export var ui_animations_enabled: bool = true
@export var quit_to_main_menu: bool = true
@export_file("*.tscn") var main_menu_scene: String = "res://Scenes/UI/MainMenu.tscn"
@export_file("*.tscn") var options_menu_scene: String = "res://Scenes/UI/OptionsMenu.tscn"

@onready var resume_button: Button = %ResumeButton
@onready var options_button: Button = %OptionsButton
@onready var quit_button: Button = %QuitButton
@onready var dimmer: ColorRect = $Dimmer
@onready var menu_bg: Control = $MenuBackground
@onready var button_container: VBoxContainer = $ButtonContainer

var _options_overlay: Control = null
var _pause_tween: Tween
var _is_closing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	
	if resume_button:
		resume_button.pressed.connect(resume_game)
	if options_button:
		options_button.pressed.connect(_on_options_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)


func _exit_tree() -> void:
	if _pause_tween and _pause_tween.is_valid():
		_pause_tween.kill()


func _input(event: InputEvent) -> void:
	var is_escape_or_pause = event.is_action_pressed("Pause")
	if not is_escape_or_pause and event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE:
			is_escape_or_pause = true
			
	if is_escape_or_pause:
		if get_viewport():
			get_viewport().set_input_as_handled()
		
		# If options overlay is currently showing, close it and return to pause menu
		if _options_overlay != null and is_instance_valid(_options_overlay) and _options_overlay.visible:
			_on_options_closed()
			return
		
		toggle_pause()


func can_pause() -> bool:
	var level_complete = get_tree().get_first_node_in_group("level_complete")
	if level_complete != null and level_complete.visible:
		return false
	
	var player = get_tree().get_first_node_in_group("player")
	if player != null:
		if player.get("IsDead") == true or player.get("_is_restarting") == true:
			return false
		if player.get("current_state") == 6: # State.DEAD
			return false
	
	return true


func toggle_pause() -> void:
	if get_tree().paused:
		resume_game()
	else:
		if can_pause():
			pause_game()


func pause_game() -> void:
	get_tree().paused = true
	visible = true
	_is_closing = false
	
	if ui_animations_enabled:
		_animate_pause_open()
	else:
		_force_final_pause_state()
	
	if resume_button:
		resume_button.call_deferred("grab_focus")


func _animate_pause_open() -> void:
	if _pause_tween and _pause_tween.is_valid():
		_pause_tween.kill()
	
	_pause_tween = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if dimmer:
		dimmer.modulate.a = 0.0
		_pause_tween.tween_property(dimmer, "modulate:a", 1.0, 0.18).set_ease(Tween.EASE_OUT)
	
	if menu_bg:
		menu_bg.pivot_offset = menu_bg.size / 2.0
		menu_bg.scale = Vector2(0.92, 0.92)
		_pause_tween.tween_property(menu_bg, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	if button_container:
		button_container.modulate.a = 0.0
		_pause_tween.tween_property(button_container, "modulate:a", 1.0, 0.2)
		
		var btns = button_container.get_children()
		for i in range(btns.size()):
			var btn = btns[i]
			if btn is Control:
				btn.modulate.a = 0.0
				var b_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				b_tween.tween_interval(0.05 + i * 0.04)
				b_tween.tween_property(btn, "modulate:a", 1.0, 0.15)
	
	# Failsafe after 1.5s
	get_tree().create_timer(1.5).timeout.connect(_force_final_pause_state)


func _force_final_pause_state() -> void:
	if dimmer: dimmer.modulate.a = 1.0
	if menu_bg: menu_bg.scale = Vector2.ONE
	if button_container:
		button_container.modulate.a = 1.0
		for btn in button_container.get_children():
			if btn is Control:
				btn.modulate.a = 1.0
				btn.visible = true


func resume_game() -> void:
	if _is_closing:
		return
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.queue_free()
		_options_overlay = null
	
	if ui_animations_enabled and visible and is_inside_tree():
		_is_closing = true
		if _pause_tween and _pause_tween.is_valid():
			_pause_tween.kill()
		_pause_tween = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		if dimmer:
			_pause_tween.tween_property(dimmer, "modulate:a", 0.0, 0.12)
		if menu_bg:
			_pause_tween.tween_property(menu_bg, "scale", Vector2(0.94, 0.94), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await _pause_tween.finished
		_is_closing = false
	
	get_tree().paused = false
	visible = false


func _on_options_pressed() -> void:
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.visible = true
		return
	
	if options_menu_scene != "" and ResourceLoader.exists(options_menu_scene):
		var scene = load(options_menu_scene) as PackedScene
		if scene != null:
			_options_overlay = scene.instantiate() as Control
			_options_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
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
	get_tree().paused = false
	Engine.time_scale = 1.0
	if quit_to_main_menu and main_menu_scene != "":
		get_tree().change_scene_to_file(main_menu_scene)
	else:
		get_tree().quit()
