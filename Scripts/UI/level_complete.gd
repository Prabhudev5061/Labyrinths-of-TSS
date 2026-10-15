class_name LevelComplete
extends Control

@export var ui_animations_enabled: bool = true
@export_file("*.tscn") var next_level_scene: String = ""
@export_file("*.tscn") var main_menu_scene: String = "res://Scenes/UI/MainMenu.tscn"
@export var max_stars: int = 3
@export var star_texture: Texture2D

@onready var title_label: Label = $TitleLabel
@onready var columns_container: HBoxContainer = $ColumnsContainer
@onready var next_level_button: Button = %NextLevelButton
@onready var coins_subtext: Label = %CoinsSubtext
@onready var secrets_stars_container: HBoxContainer = %SecretsStarsContainer
@onready var coins_stars_container: HBoxContainer = %CoinsStarsContainer
@onready var one_shot_stars_container: HBoxContainer = %OneShotStarsContainer

const COLOR_FILLED = Color(1.0, 0.88, 0.52, 1.0)
const COLOR_EMPTY = Color(0.25, 0.15, 0.1, 0.35)

var _star_tween: Tween
var _title_tween: Tween
var _count_tween: Tween
var _pulse_tween: Tween
var _orig_title_y: float = 46.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("level_complete")
	
	if title_label:
		_orig_title_y = title_label.position.y
	
	if star_texture == null and ResourceLoader.exists("res://Assets/UI/star_icon.png"):
		star_texture = load("res://Assets/UI/star_icon.png")
	
	if next_level_button:
		next_level_button.pressed.connect(_on_next_level_pressed)


func _exit_tree() -> void:
	_kill_all_tweens()
	_force_final_visual_state()
	if is_inside_tree() and get_tree():
		get_tree().paused = false


func _kill_all_tweens() -> void:
	if _star_tween and _star_tween.is_valid():
		_star_tween.kill()
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
	if _count_tween and _count_tween.is_valid():
		_count_tween.kill()
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()


func _get_game_state() -> Node:
	if has_node("/root/GameState"):
		return get_node("/root/GameState")
	return null


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_F9:
			if get_viewport():
				get_viewport().set_input_as_handled()
			var gs = _get_game_state()
			if gs and gs.has_method("compute_stars"):
				var stars = gs.compute_stars()
				show_results(stars.secrets, stars.coins, stars.one_shot)
			else:
				show_results(3, 3, 3)


func show_results(secrets_stars: int, coin_stars: int, one_shot_stars: int) -> void:
	if is_inside_tree() and get_tree():
		get_tree().paused = true
	visible = true
	_kill_all_tweens()
	
	secrets_stars = clampi(secrets_stars, 0, max_stars)
	coin_stars = clampi(coin_stars, 0, max_stars)
	one_shot_stars = clampi(one_shot_stars, 0, max_stars)
	
	_setup_star_row(secrets_stars_container, secrets_stars)
	_setup_star_row(coins_stars_container, coin_stars)
	_setup_star_row(one_shot_stars_container, one_shot_stars)
	
	if ui_animations_enabled:
		_animate_sequence(secrets_stars, coin_stars, one_shot_stars)
	else:
		_set_coins_text_final()
		for container in [secrets_stars_container, coins_stars_container, one_shot_stars_container]:
			if container:
				for c in container.get_children():
					if c is Control:
						c.scale = Vector2.ONE
	
	var failsafe_timer = get_tree().create_timer(1.5, true, false, true)
	failsafe_timer.timeout.connect(func():
		_force_final_visual_state()
	)
	
	if next_level_button:
		next_level_button.call_deferred("grab_focus")


func _force_final_visual_state() -> void:
	if title_label:
		title_label.position.y = _orig_title_y
		title_label.modulate.a = 1.0
	if columns_container:
		for col in columns_container.get_children():
			if col is Control:
				col.modulate.a = 1.0
	for container in [secrets_stars_container, coins_stars_container, one_shot_stars_container]:
		if container:
			for star in container.get_children():
				if star is Control:
					star.scale = Vector2.ONE
	_set_coins_text_final()
	if next_level_button:
		next_level_button.modulate.a = 1.0


func _setup_star_row(container: HBoxContainer, filled_count: int) -> void:
	if container == null:
		return
	
	for child in container.get_children():
		child.queue_free()
	
	for i in range(max_stars):
		var star = TextureRect.new()
		star.texture = star_texture
		star.custom_minimum_size = Vector2(12, 12)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.pivot_offset = Vector2(6, 6)
		
		var is_filled = (i < filled_count)
		star.modulate = COLOR_FILLED if is_filled else COLOR_EMPTY
		star.set_meta("filled", is_filled)
		star.scale = Vector2.ZERO
		container.add_child(star)


func _animate_sequence(secrets_stars: int, coin_stars: int, one_shot_stars: int) -> void:
	# 1. Title drops in with bounce
	if title_label:
		title_label.position.y = -30.0
		title_label.modulate.a = 0.0
		_title_tween = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_title_tween.tween_property(title_label, "position:y", _orig_title_y, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_title_tween.tween_property(title_label, "modulate:a", 1.0, 0.2)
	
	# 2. Columns appear one after another
	var cols = []
	if columns_container:
		cols = columns_container.get_children()
	for i in range(cols.size()):
		var col = cols[i]
		if col is Control:
			col.modulate.a = 0.0
			var c_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			c_tween.tween_interval(0.12 + i * 0.16)
			c_tween.tween_property(col, "modulate:a", 1.0, 0.25).set_ease(Tween.EASE_OUT)
	
	# 3. Coins number counts up
	_start_coin_count_up()
	
	# 4. Stars pop in with overshoot and sparkle
	_animate_stars_staggered()
	
	# 5. Check celebratory burst and gentle pulse on Next Level button
	var total_stars = secrets_stars + coin_stars + one_shot_stars
	var max_possible = max_stars * 3
	var seq_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	seq_tween.tween_interval(1.1)
	seq_tween.tween_callback(func():
		if total_stars >= max_possible:
			_celebratory_burst()
		_start_next_level_pulse()
	)


func _start_coin_count_up() -> void:
	if coins_subtext == null:
		return
	var gs = _get_game_state()
	var collected = gs.get_collected() if gs and gs.has_method("get_collected") else 0
	var total = gs.get_total() if gs and gs.has_method("get_total") else 0
	
	coins_subtext.text = "0 / " + str(total)
	if collected > 0:
		_count_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_count_tween.tween_interval(0.3)
		for c in range(1, collected + 1):
			_count_tween.tween_callback(func():
				coins_subtext.text = str(c) + " / " + str(total)
			)
			_count_tween.tween_interval(0.15)


func _set_coins_text_final() -> void:
	if coins_subtext == null:
		return
	var gs = _get_game_state()
	var collected = gs.get_collected() if gs and gs.has_method("get_collected") else 0
	var total = gs.get_total() if gs and gs.has_method("get_total") else 0
	coins_subtext.text = str(collected) + " / " + str(total)


func _animate_stars_staggered() -> void:
	var all_stars: Array[TextureRect] = []
	for container in [secrets_stars_container, coins_stars_container, one_shot_stars_container]:
		if container:
			for child in container.get_children():
				if child is TextureRect:
					all_stars.append(child)
	
	if all_stars.size() == 0:
		return
	
	_star_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_star_tween.tween_interval(0.25)
	
	for star in all_stars:
		var is_filled = star.get_meta("filled", false)
		_star_tween.tween_property(star, "scale", Vector2.ONE, 0.12).from(Vector2.ZERO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if is_filled:
			_star_tween.tween_callback(func():
				_spawn_star_sparkle(star)
			)
		_star_tween.tween_interval(0.06)


func _spawn_star_sparkle(star: TextureRect) -> void:
	var ce = get_node_or_null("/root/CombatEffects")
	if ce and star:
		var pos = star.global_position + star.size / 2.0
		ce.spawn_pickup_burst(self, pos, Color(1.0, 0.88, 0.52, 1.0), Color(1.0, 1.0, 0.8, 1.0))


func _celebratory_burst() -> void:
	var ce = get_node_or_null("/root/CombatEffects")
	if ce:
		var center_pos = get_viewport_rect().size / 2.0
		ce.spawn_pickup_burst(self, center_pos, Color(1.0, 0.85, 0.2, 1.0), Color(1.0, 1.0, 0.75, 1.0))


func _start_next_level_pulse() -> void:
	if next_level_button == null:
		return
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	next_level_button.pivot_offset = next_level_button.size / 2.0
	_pulse_tween = create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pulse_tween.tween_property(next_level_button, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(next_level_button, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_next_level_pressed() -> void:
	_kill_all_tweens()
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
