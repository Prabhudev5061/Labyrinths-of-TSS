class_name PauseMenu
extends Control

@export var quit_to_main_menu: bool = true
@export_file("*.tscn") var main_menu_scene: String = "res://Scenes/UI/MainMenu.tscn"
@export_file("*.tscn") var options_menu_scene: String = "res://Scenes/UI/OptionsMenu.tscn"

@onready var resume_button: Button = %ResumeButton
@onready var options_button: Button = %OptionsButton
@onready var quit_button: Button = %QuitButton

var _options_overlay: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	
	if resume_button:
		resume_button.pressed.connect(resume_game)
	if options_button:
		options_button.pressed.connect(_on_options_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)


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
	# 1. Do not allow pause if LevelComplete screen is active
	var level_complete = get_tree().get_first_node_in_group("level_complete")
	if level_complete != null and level_complete.visible:
		return false
	
	# 2. Do not allow pause if player is dead or level is restarting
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
	if resume_button:
		resume_button.call_deferred("grab_focus")


func resume_game() -> void:
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.queue_free()
		_options_overlay = null
		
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
			return


func _on_options_closed() -> void:
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.queue_free()
		_options_overlay = null
	if options_button and visible:
		options_button.call_deferred("grab_focus")


func _on_quit_pressed() -> void:
	# Ensure tree is unpaused and time scale is normal before exiting
	get_tree().paused = false
	Engine.time_scale = 1.0
	
	if quit_to_main_menu and main_menu_scene != "":
		get_tree().call_deferred("change_scene_to_file", main_menu_scene)
	else:
		get_tree().quit()


func _exit_tree() -> void:
	# Guarantee game never remains paused when unloading/changing scenes
	if get_tree():
		get_tree().paused = false
