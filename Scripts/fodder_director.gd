class_name FodderDirector
extends Node2D

## Fodder Spawn Director: Dynamically spawns weak tinted fodder enemies around the player
## as a vital healing fuel source in the bleed survival loop.

@export_group("Caps & Limits")
## Maximum total concurrent alive fodder enemies.
@export var max_alive: int = 3
## Maximum concurrent flying fodder enemies (FlyingEye).
@export var max_flying_alive: int = 1

@export_group("Spawn Timing")
## Base interval between spawn attempts in seconds.
@export var spawn_interval: float = 6.0
## Minimum spawn interval when player health is critically low.
@export var min_spawn_interval: float = 2.5
## Initial delay after level start or restart before spawning begins.
@export var start_delay: float = 4.0
## Health ratio above which spawning pauses to avoid swarming healthy players.
@export var high_health_threshold: float = 0.8
## Radius around player to count regular enemies for soft-limit crowding prevention.
@export var crowd_radius: float = 160.0
## Maximum regular enemies allowed within crowd_radius before pausing spawns.
@export var max_crowd_enemies: int = 2

@export_group("Rescue Guarantee")
## Health ratio below which rescue spawn guarantee activates.
@export var rescue_threshold: float = 0.35
## Radius within which lack of any enemy triggers emergency rescue spawn.
@export var rescue_radius: float = 250.0
## Delay before emergency rescue spawn triggers.
@export var rescue_delay: float = 1.0

@export_group("Spawn Geometry")
## Minimum horizontal distance from player for spawn points.
@export var min_spawn_distance: float = 120.0
## Maximum horizontal distance from player for spawn points.
@export var max_spawn_distance: float = 200.0
## Extra margin around camera rect for flying spawns.
@export var camera_margin: float = 30.0
## Minimum distance from any existing enemy.
@export var min_separation: float = 30.0
## Maximum candidate spot attempts per spawn cycle.
@export var max_attempts: int = 8

@export_group("Despawn")
## Distance from player beyond which off-screen fodder begins despawn countdown.
@export var despawn_distance: float = 450.0
## Time in seconds off-screen beyond despawn_distance before quiet removal.
@export var despawn_time: float = 6.0

@export_group("Variant Weights")
@export var skeleton_weight: int = 35
@export var mushroom_weight: int = 30
@export var goblin_weight: int = 15
@export var flying_eye_weight: int = 20

# Preloaded Fodder Scenes
const SKELETON_FODDER = preload("res://Scenes/Fodder/Skeleton_Fodder.tscn")
const MUSHROOM_FODDER = preload("res://Scenes/Fodder/Mushroom_Fodder.tscn")
const FLYING_EYE_FODDER = preload("res://Scenes/Fodder/FlyingEye_Fodder.tscn")
const GOBLIN_FODDER = preload("res://Scenes/Fodder/Goblin_Fodder.tscn")

enum FodderType { SKELETON, MUSHROOM, GOBLIN, FLYING_EYE }

# Runtime State
var _alive_count: int = 0
var _flying_alive_count: int = 0
var _spawn_timer: float = 0.0
var _start_delay_timer: float = 0.0
var _rescue_timer: float = 0.0

var _last_spawned_type: int = -1
var _consecutive_type_count: int = 0

var _spawned_fodder: Array[CharacterBody2D] = []
var _far_timers: Dictionary = {}

var _player: CharacterBody2D = null
var _enemies_container: Node = null


func _ready() -> void:
	add_to_group("fodder_director")
	_start_delay_timer = start_delay
	_spawn_timer = get_current_spawn_interval()
	_locate_player_and_container()


func _locate_player_and_container() -> void:
	var tree = get_tree()
	if tree == null:
		return
	
	_player = tree.get_first_node_in_group("player") as CharacterBody2D
	
	# Locate or designate Enemies container
	var scene = tree.current_scene
	if scene != null:
		_enemies_container = scene.find_child("Enemies", true, false)
	if _enemies_container == null:
		var p = get_parent()
		while p != null:
			var found = p.find_child("Enemies", true, false)
			if found != null:
				_enemies_container = found
				break
			p = p.get_parent()
	if _enemies_container == null:
		_enemies_container = self


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	
	if _player == null or not is_instance_valid(_player):
		_locate_player_and_container()
		if _player == null or not is_instance_valid(_player):
			return
	
	# Handle start delay
	if _start_delay_timer > 0.0:
		_start_delay_timer = maxf(0.0, _start_delay_timer - delta)
		return
	
	# Process despawn checks on active fodder
	_process_despawns(delta)
	
	# Synchronize active count periodically
	_clean_spawned_list()
	
	# Check whether level or player state allows spawning
	if not _can_spawn():
		return
	
	# Rescue Guarantee Check
	var hp_ratio = clampf(float(_player.Health) / float(_player.MaxHealth), 0.0, 1.0)
	if hp_ratio < rescue_threshold:
		if _count_enemies_in_radius(_player.global_position, rescue_radius) == 0:
			_rescue_timer += delta
			if _rescue_timer >= rescue_delay:
				_rescue_timer = 0.0
				if _alive_count < max_alive:
					_try_spawn()
					_spawn_timer = get_current_spawn_interval()
					return
		else:
			_rescue_timer = 0.0
	else:
		_rescue_timer = 0.0
	
	# Standard Spawn Timer
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		if _alive_count < max_alive:
			var success = _try_spawn()
			if success:
				_spawn_timer = get_current_spawn_interval()
			else:
				_spawn_timer = 1.0 # Retry soon if candidate spot failed
		else:
			_spawn_timer = 1.5


func _can_spawn() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if _player.get("IsDead") == true or (_player.get("current_state") != null and _player.current_state == _player.State.DEAD):
		return false
	
	# Check LevelRules opt-out
	var scene = get_tree().current_scene
	if scene != null:
		var rules = scene.find_child("LevelRules", true, false)
		if rules != null and "fodder_enabled" in rules and not rules.fodder_enabled:
			return false
	
	# Check level complete screen
	if Engine.has_singleton("GameState"):
		var gs = Engine.get_singleton("GameState")
		if gs != null and "is_level_complete" in gs and gs.is_level_complete:
			return false
	
	# Check high health threshold
	var hp_ratio = clampf(float(_player.Health) / float(_player.MaxHealth), 0.0, 1.0)
	if hp_ratio > high_health_threshold:
		return false
	
	# Check if player is in SafeZone
	if _is_pos_in_safe_zone(_player.global_position):
		return false
	
	# Check crowding by regular enemies
	var regular_crowd = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and not e.get("IsDead"):
			if e.get("tier") != 1: # Not FODDER
				if e.global_position.distance_to(_player.global_position) <= crowd_radius:
					regular_crowd += 1
	if regular_crowd >= max_crowd_enemies:
		return false
	
	return true


func get_current_spawn_interval() -> float:
	if _player == null or not is_instance_valid(_player):
		return spawn_interval
	var hp_ratio = clampf(float(_player.Health) / float(_player.MaxHealth), 0.0, 1.0)
	var t = clampf(hp_ratio / high_health_threshold, 0.0, 1.0)
	var base = lerpf(min_spawn_interval, spawn_interval, t)
	return base + randf_range(-0.5, 0.5)


func _try_spawn() -> bool:
	var chosen_type = _select_fodder_type()
	var is_flying = (chosen_type == FodderType.FLYING_EYE)
	
	var cam_rect = get_camera_world_rect()
	var spawn_pos = null
	
	for attempt in range(max_attempts):
		if is_flying:
			spawn_pos = _find_flying_spawn(cam_rect, _player.global_position)
		else:
			# Alternate left/right side or choose randomly outside camera
			var side = 1.0 if (attempt % 2 == 0) else -1.0
			var cand_x = 0.0
			if cam_rect.size != Vector2.ZERO and attempt < 4:
				cand_x = (cam_rect.end.x + randf_range(15.0, 50.0)) if side > 0.0 else (cam_rect.position.x - randf_range(15.0, 50.0))
			else:
				cand_x = _player.global_position.x + randf_range(min_spawn_distance, max_spawn_distance) * side
			
			spawn_pos = _find_ground_spawn(cand_x, _player.global_position.y)
		
		if spawn_pos != null:
			break
	
	# If ground spawn spots were blocked by pit/safezone, try flying spawn as fallback
	if spawn_pos == null and _flying_alive_count < max_flying_alive:
		chosen_type = FodderType.FLYING_EYE
		is_flying = true
		spawn_pos = _find_flying_spawn(cam_rect, _player.global_position)
	
	if spawn_pos == null:
		return false
	
	# Spawn enemy instance
	var scene: PackedScene = null
	match chosen_type:
		FodderType.SKELETON:
			scene = SKELETON_FODDER
		FodderType.MUSHROOM:
			scene = MUSHROOM_FODDER
		FodderType.GOBLIN:
			scene = GOBLIN_FODDER
		FodderType.FLYING_EYE:
			scene = FLYING_EYE_FODDER
	
	if scene == null:
		return false
	
	var instance = scene.instantiate() as CharacterBody2D
	if instance == null:
		return false
	
	instance.global_position = spawn_pos
	
	if _enemies_container != null and is_instance_valid(_enemies_container):
		_enemies_container.add_child(instance)
	else:
		add_child(instance)
	
	_alive_count += 1
	if is_flying:
		_flying_alive_count += 1
	
	_spawned_fodder.append(instance)
	
	# Connect tree_exited to adjust counts
	instance.tree_exited.connect(_on_fodder_tree_exited.bind(instance, is_flying))
	
	# Update consecutive type count
	if chosen_type == _last_spawned_type:
		_consecutive_type_count += 1
	else:
		_last_spawned_type = chosen_type
		_consecutive_type_count = 1
	
	return true


func _on_fodder_tree_exited(node: CharacterBody2D, is_flying: bool) -> void:
	_alive_count = maxi(0, _alive_count - 1)
	if is_flying:
		_flying_alive_count = maxi(0, _flying_alive_count - 1)
	_spawned_fodder.erase(node)
	_far_timers.erase(node)


func _select_fodder_type() -> int:
	var weights = {
		FodderType.SKELETON: skeleton_weight,
		FodderType.MUSHROOM: mushroom_weight,
		FodderType.GOBLIN: goblin_weight,
		FodderType.FLYING_EYE: flying_eye_weight
	}
	
	if _flying_alive_count >= max_flying_alive:
		weights[FodderType.FLYING_EYE] = 0
	
	if _consecutive_type_count >= 2 and _last_spawned_type != -1:
		weights[_last_spawned_type] = 0
	
	var total = 0
	for t in weights:
		total += weights[t]
	
	if total <= 0:
		return FodderType.SKELETON
	
	var roll = randi_range(1, total)
	var acc = 0
	for t in weights:
		acc += weights[t]
		if roll <= acc:
			return t
	
	return FodderType.SKELETON


func _find_ground_spawn(candidate_x: float, player_y: float) -> Variant:
	var space_state = get_world_2d().direct_space_state
	var from_pt = Vector2(candidate_x, player_y - 120.0)
	var to_pt = Vector2(candidate_x, player_y + 120.0)
	
	var ray = PhysicsRayQueryParameters2D.create(from_pt, to_pt, 1)
	var hit = space_state.intersect_ray(ray)
	if hit.is_empty():
		return null
	
	var floor_pos = hit.position as Vector2
	
	# Void check (below y = 320 is void in Test_Level)
	if floor_pos.y >= 320.0:
		return null
	
	# Space clear / wall check
	if not _is_space_clear(floor_pos, 10.0, 24.0):
		return null
	
	# SafeZone check
	if _is_pos_in_safe_zone(floor_pos):
		return null
	
	# Ledge / pit check: check ground 10px left and right
	var ray_l = PhysicsRayQueryParameters2D.create(floor_pos + Vector2(-10, -5), floor_pos + Vector2(-10, 25), 1)
	var ray_r = PhysicsRayQueryParameters2D.create(floor_pos + Vector2(10, -5), floor_pos + Vector2(10, 25), 1)
	if space_state.intersect_ray(ray_l).is_empty() and space_state.intersect_ray(ray_r).is_empty():
		return null # Floating needle
	
	# Enemy separation check
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy) and not enemy.get("IsDead"):
			if enemy.global_position.distance_to(floor_pos) < min_separation:
				return null
	
	return floor_pos


func _find_flying_spawn(cam_rect: Rect2, player_pos: Vector2) -> Variant:
	var rect = cam_rect.grow(camera_margin)
	var pt = Vector2(
		randf_range(rect.position.x, rect.end.x),
		randf_range(rect.position.y + 20.0, rect.end.y - 40.0)
	)
	
	if pt.distance_to(player_pos) < min_spawn_distance:
		return null
	
	if pt.y >= 300.0:
		return null
	
	if not _is_space_clear(pt, 12.0, 20.0):
		return null
	
	if _is_pos_in_safe_zone(pt):
		return null
	
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy) and not enemy.get("IsDead"):
			if enemy.global_position.distance_to(pt) < min_separation:
				return null
	
	return pt


func _is_space_clear(pos: Vector2, shape_radius: float = 10.0, shape_height: float = 24.0, exclude: Array = []) -> bool:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var shape = CapsuleShape2D.new()
	shape.radius = shape_radius
	shape.height = shape_height
	query.shape = shape
	query.transform = Transform2D(0.0, pos - Vector2(0, shape_height * 0.5))
	query.collision_mask = 1 # Solid world
	if not exclude.is_empty():
		var rids: Array[RID] = []
		for item in exclude:
			if item is RID:
				rids.append(item)
			elif item is CollisionObject2D:
				rids.append(item.get_rid())
		query.exclude = rids
	var hits = space_state.intersect_shape(query, 1)
	return hits.is_empty()


func _is_pos_in_safe_zone(pos: Vector2) -> bool:
	var zones = get_tree().get_nodes_in_group("safe_zone")
	for zone in zones:
		if is_instance_valid(zone) and zone is Node2D:
			if zone.has_method("contains_point"):
				if zone.contains_point(pos):
					return true
			else:
				var rad = zone.radius if "radius" in zone else 60.0
				if zone.global_position.distance_to(pos) <= rad:
					return true
	return false


func _count_enemies_in_radius(pos: Vector2, radius: float) -> int:
	var count = 0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and not enemy.get("IsDead"):
			if enemy.global_position.distance_to(pos) <= radius:
				count += 1
	return count


func _process_despawns(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	
	for enemy in _spawned_fodder:
		if not is_instance_valid(enemy) or enemy.get("IsDead") == true:
			continue
		
		var dist = enemy.global_position.distance_to(_player.global_position)
		var on_screen = is_pos_on_screen(enemy.global_position, 20.0)
		
		if dist > despawn_distance and not on_screen:
			var timer = _far_timers.get(enemy, 0.0) + delta
			_far_timers[enemy] = timer
			if timer >= despawn_time:
				_far_timers.erase(enemy)
				enemy.queue_free() # Quiet free: no death animation, no heal orbs
		else:
			_far_timers.erase(enemy)


func _clean_spawned_list() -> void:
	_spawned_fodder = _spawned_fodder.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	_alive_count = _spawned_fodder.size()
	var flying = 0
	for e in _spawned_fodder:
		if e.get("tier") == 1 and e is CharacterBody2D and "fall_on_death" in e and not e.is_on_floor():
			# Check if flying enemy
			if e.scene_file_path.ends_with("FlyingEye_Fodder.tscn"):
				flying += 1
	_flying_alive_count = flying


func get_camera_world_rect() -> Rect2:
	var cam = get_viewport().get_camera_2d()
	if cam:
		var vp_size = get_viewport().get_visible_rect().size
		var zoom = cam.zoom if cam.zoom != Vector2.ZERO else Vector2.ONE
		var half_size = (vp_size / zoom) * 0.5
		var center = cam.get_screen_center_position()
		return Rect2(center - half_size, half_size * 2.0)
	elif _player:
		var vp_size = get_viewport().get_visible_rect().size
		return Rect2(_player.global_position - vp_size * 0.5, vp_size)
	return Rect2()


func is_pos_on_screen(pos: Vector2, margin: float = 0.0) -> bool:
	var rect = get_camera_world_rect()
	if rect.size == Vector2.ZERO:
		return false
	return rect.grow(margin).has_point(pos)
