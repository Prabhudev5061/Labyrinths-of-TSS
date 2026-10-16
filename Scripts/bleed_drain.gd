class_name BleedDrain
extends Node

## Settings resource governing bleed drain rate, grace periods, and floors.
@export var settings: Resource

var player: CharacterBody2D = null

# Runtime state
var accumulator: float = 0.0
var spawn_grace_timer: float = 0.0
var kill_grace_timer: float = 0.0
var kill_chain_count: int = 0
var is_in_safe_zone: bool = false
var total_hp_drained: int = 0
var is_bleeding: bool = false

# HUD & Debug references
var _hud: Node = null
var _debug_canvas: CanvasLayer = null
var _debug_label: Label = null
var _debug_overlay_visible: bool = false


func _ready() -> void:
	if settings == null:
		settings = load("res://Resources/bleed_settings.tres")
		if settings == null:
			var s_script = load("res://Scripts/bleed_settings.gd")
			settings = s_script.new()
	
	player = get_parent() as CharacterBody2D
	if player == null:
		var p = get_tree().get_first_node_in_group("player")
		if p is CharacterBody2D:
			player = p as CharacterBody2D
	
	_setup_debug_overlay()
	reset_bleed()
	_connect_existing_enemies()
	get_tree().node_added.connect(_on_node_added)


func reset_bleed() -> void:
	accumulator = 0.0
	kill_grace_timer = 0.0
	kill_chain_count = 0
	total_hp_drained = 0
	is_bleeding = false
	if settings != null:
		spawn_grace_timer = settings.grace_period_on_spawn
	else:
		spawn_grace_timer = 3.0


func _setup_debug_overlay() -> void:
	_debug_canvas = CanvasLayer.new()
	_debug_canvas.layer = 120
	_debug_canvas.name = "BleedDebugCanvas"
	
	_debug_label = Label.new()
	_debug_label.name = "BleedDebugLabel"
	_debug_label.position = Vector2(10, 50)
	_debug_label.add_theme_font_size_override("font_size", 9)
	_debug_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4, 1.0))
	_debug_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_debug_label.add_theme_constant_override("outline_size", 2)
	_debug_label.visible = false
	
	_debug_canvas.add_child(_debug_label)
	add_child(_debug_canvas)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F10:
			_debug_overlay_visible = not _debug_overlay_visible
			if _debug_label:
				_debug_label.visible = _debug_overlay_visible


func _connect_existing_enemies() -> void:
	var enemies = get_tree().get_nodes_in_group("enemy")
	for e in enemies:
		_connect_enemy(e)


func _on_node_added(node: Node) -> void:
	if node.is_in_group("enemy"):
		_connect_enemy(node)


func _connect_enemy(node: Node) -> void:
	if node.has_signal("died"):
		if not node.died.is_connected(_on_enemy_died):
			node.died.connect(_on_enemy_died)


func _on_enemy_died(_heal_or_arg1 = null, _pos_or_arg2 = null) -> void:
	if settings == null:
		return
	kill_chain_count += 1
	var bonus = float(kill_chain_count - 1) * settings.kill_chain_decay_bonus
	var duration = minf(settings.kill_grace_duration + bonus, settings.max_kill_grace)
	kill_grace_timer = maxf(kill_grace_timer, duration)


func _check_safe_zone() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var zones = get_tree().get_nodes_in_group("safe_zone")
	for zone in zones:
		if is_instance_valid(zone) and zone is Node2D:
			if zone.has_method("contains_point"):
				if zone.contains_point(player.global_position):
					return true
			else:
				var rad = zone.radius if "radius" in zone else 60.0
				if player.global_position.distance_to(zone.global_position) <= rad:
					return true
	return false


func _is_bleed_enabled_for_level() -> bool:
	if settings == null or not settings.enabled_by_default:
		return false
	var scene = get_tree().current_scene
	if scene != null:
		if "enable_bleed" in scene and not scene.enable_bleed:
			return false
		var rules = scene.find_child("LevelRules", true, false)
		if rules != null and "enable_bleed" in rules and not rules.enable_bleed:
			return false
	return true


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or settings == null:
		return
	
	is_in_safe_zone = _check_safe_zone()
	
	# Update timers
	if spawn_grace_timer > 0.0:
		spawn_grace_timer = maxf(0.0, spawn_grace_timer - delta)
	
	if kill_grace_timer > 0.0:
		kill_grace_timer = maxf(0.0, kill_grace_timer - delta)
		if kill_grace_timer <= 0.0:
			kill_chain_count = 0
	
	# Check pause conditions
	var is_tree_paused = get_tree().paused
	var is_player_dead = player.IsDead or (player.get("current_state") != null and player.current_state == player.State.DEAD)
	var is_grace_active = (spawn_grace_timer > 0.0) or (kill_grace_timer > 0.0)
	var is_level_opt_out = not _is_bleed_enabled_for_level()
	var is_hp_at_floor = player.Health <= settings.bleed_floor
	
	if is_tree_paused or is_player_dead or is_in_safe_zone or is_grace_active or is_level_opt_out or is_hp_at_floor:
		is_bleeding = false
		_update_hud_and_debug()
		return
	
	# Actively bleeding
	is_bleeding = true
	accumulator += settings.base_bleed_rate * delta
	
	if accumulator >= 1.0:
		var drain_int = int(accumulator)
		accumulator -= float(drain_int)
		var hp_before = player.Health
		player.apply_bleed(drain_int, settings.bleed_floor)
		var drained = hp_before - player.Health
		total_hp_drained += drained
	
	_update_hud_and_debug()


func _update_hud_and_debug() -> void:
	# Update HUD status if HUD exists
	if _hud == null:
		_hud = get_tree().get_first_node_in_group("player_hud")
		if _hud == null:
			var tree = get_tree()
			if tree and tree.current_scene:
				_hud = tree.current_scene.find_child("PlayerHUD", true, false)
	
	if _hud != null and _hud.has_method("set_bleed_status"):
		var in_grace = (spawn_grace_timer > 0.0) or (kill_grace_timer > 0.0)
		_hud.set_bleed_status(is_bleeding, in_grace)
	
	# Update Debug Overlay
	if _debug_label != null and _debug_overlay_visible:
		var rate_str = "%.1f HP/s" % settings.base_bleed_rate
		var grace_rem = maxf(spawn_grace_timer, kill_grace_timer)
		_debug_label.text = "BLEED SURVIVAL (F10)\nStatus: %s\nRate: %s\nAccumulator: %.3f\nSpawn Grace: %.2fs\nKill Grace: %.2fs (Chain: %d)\nSafe Zone: %s\nTotal Drained: %d HP\nPlayer HP: %d" % [
			"BLEEDING" if is_bleeding else ("GRACE" if grace_rem > 0.0 else ("SAFE ZONE" if is_in_safe_zone else "PAUSED")),
			rate_str,
			accumulator,
			spawn_grace_timer,
			kill_grace_timer,
			kill_chain_count,
			"YES" if is_in_safe_zone else "NO",
			total_hp_drained,
			player.Health if player else 0
		]
