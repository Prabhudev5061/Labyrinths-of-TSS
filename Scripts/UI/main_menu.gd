class_name MainMenu
extends Control

@export_file("*.tscn") var first_level_scene: String = "res://Scenes/Test_Level.tscn"
@export_file("*.tscn") var options_menu_scene: String = "res://Scenes/UI/OptionsMenu.tscn"

var new_game_button: Button
var options_button: Button
var quit_button: Button

var _options_overlay: Control = null


func _ready() -> void:
	# Ensure clean engine state on main menu load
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


func _on_new_game_pressed() -> void:
	# Ensure tree is completely unpaused and at normal time scale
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
			return
	
	print("[MainMenu] Options menu scene not found yet (will be implemented in Task 3).")


func _on_options_closed() -> void:
	if _options_overlay != null and is_instance_valid(_options_overlay):
		_options_overlay.queue_free()
		_options_overlay = null
	if options_button:
		options_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
