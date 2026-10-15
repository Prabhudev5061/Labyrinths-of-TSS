class_name LevelComplete
extends Control

@export_file("*.tscn") var next_level_scene: String = ""
@export_file("*.tscn") var main_menu_scene: String = "res://Scenes/UI/MainMenu.tscn"
@export var max_stars: int = 3
@export var star_texture: Texture2D

@onready var next_level_button: Button = %NextLevelButton
@onready var coins_subtext: Label = %CoinsSubtext
@onready var secrets_stars_container: HBoxContainer = %SecretsStarsContainer
@onready var coins_stars_container: HBoxContainer = %CoinsStarsContainer
@onready var one_shot_stars_container: HBoxContainer = %OneShotStarsContainer

const COLOR_FILLED = Color(1.0, 0.88, 0.52, 1.0)
const COLOR_EMPTY = Color(0.25, 0.15, 0.1, 0.35)

var _star_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("level_complete")
	
	if star_texture == null and ResourceLoader.exists("res://Assets/UI/star_icon.png"):
		star_texture = load("res://Assets/UI/star_icon.png")
	
	if next_level_button:
		next_level_button.pressed.connect(_on_next_level_pressed)


func _get_game_state() -> Node:
	if has_node("/root/GameState"):
		return get_node("/root/GameState")
	return null


func _unhandled_input(event: InputEvent) -> void:
	# Debug-only preview trigger (F9)
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_F9:
			if get_viewport():
				get_viewport().set_input_as_handled()
			# Trigger level complete from GameState computed stars
			var gs = _get_game_state()
			if gs and gs.has_method("compute_stars"):
				var stars = gs.compute_stars()
				show_results(stars.secrets, stars.coins, stars.one_shot)
			else:
				show_results(0, 3, 3)


## LEVEL COMPLETION HOOK:
## Future level exit gate or all_coins_collected listener should call this method:
## var stars = GameState.compute_stars()
## show_results(stars.secrets, stars.coins, stars.one_shot)
func show_results(secrets_stars: int, coin_stars: int, one_shot_stars: int) -> void:
	if is_inside_tree() and get_tree():
		get_tree().paused = true
	visible = true
	
	# Update coins ratio text
	if coins_subtext:
		var gs = _get_game_state()
		if gs and gs.has_method("get_collected") and gs.has_method("get_total"):
			var collected = gs.get_collected()
			var total = gs.get_total()
			coins_subtext.text = str(collected) + " / " + str(total)
		else:
			coins_subtext.text = "0 / 0"
	
	# Clamp stars
	secrets_stars = clampi(secrets_stars, 0, max_stars)
	coin_stars = clampi(coin_stars, 0, max_stars)
	one_shot_stars = clampi(one_shot_stars, 0, max_stars)
	
	# Setup star icons
	_setup_star_row(secrets_stars_container, secrets_stars)
	_setup_star_row(coins_stars_container, coin_stars)
	_setup_star_row(one_shot_stars_container, one_shot_stars)
	
	# Staggered pop-in animation
	_animate_stars()
	
	if next_level_button:
		next_level_button.call_deferred("grab_focus")


func _setup_star_row(container: HBoxContainer, filled_count: int) -> void:
	if container == null:
		return
	
	for child in container.get_children():
		child.queue_free()
	
	for i in range(max_stars):
		var star = TextureRect.new()
		star.texture = star_texture
		star.custom_minimum_size = Vector2(16, 16)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.pivot_offset = Vector2(8, 8)
		
		var is_filled = (i < filled_count)
		star.modulate = COLOR_FILLED if is_filled else COLOR_EMPTY
		star.set_meta("filled", is_filled)
		
		# Start invisible for pop-in tween
		star.scale = Vector2.ZERO
		container.add_child(star)


func _animate_stars() -> void:
	if _star_tween and _star_tween.is_valid():
		_star_tween.kill()
	
	var all_stars: Array[TextureRect] = []
	for container in [secrets_stars_container, coins_stars_container, one_shot_stars_container]:
		if container:
			for child in container.get_children():
				if child is TextureRect:
					all_stars.append(child)
	
	if all_stars.size() > 0:
		_star_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for star in all_stars:
			_star_tween.tween_property(star, "scale", Vector2.ONE, 0.08).from(Vector2.ZERO)
			_star_tween.tween_interval(0.04)


func _on_next_level_pressed() -> void:
	if is_inside_tree() and get_tree():
		get_tree().paused = false
	Engine.time_scale = 1.0
	
	if next_level_scene != "":
		if is_inside_tree() and get_tree():
			get_tree().call_deferred("change_scene_to_file", next_level_scene)
	elif main_menu_scene != "":
		if is_inside_tree() and get_tree():
			get_tree().call_deferred("change_scene_to_file", main_menu_scene)
	else:
		if is_inside_tree() and get_tree():
			get_tree().quit()


func _exit_tree() -> void:
	if is_inside_tree() and get_tree():
		get_tree().paused = false
