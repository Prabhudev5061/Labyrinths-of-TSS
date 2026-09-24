class_name TargetLockSystem
extends Node

signal target_acquired(target: Node2D)
signal target_lost(target: Node2D)
signal target_switched(new_target: Node2D)

@export var lock_on_range: float = 240.0
@export var max_break_distance: float = 340.0

var current_target: Node2D = null

func is_locked() -> bool:
	return current_target != null and is_instance_valid(current_target)

func get_lock_target() -> Node2D:
	if is_locked():
		return current_target
	return null

func toggle_lock(player: CharacterBody2D, facing_dir: float) -> void:
	if is_locked():
		clear_target()
	else:
		var target := _find_best_target(player, facing_dir)
		if target:
			set_target(target)

func set_target(target: Node2D) -> void:
	if current_target != target:
		current_target = target
		target_acquired.emit(current_target)

func clear_target() -> void:
	if current_target != null:
		var old := current_target
		current_target = null
		target_lost.emit(old)

func switch_target(direction: int, player: CharacterBody2D) -> void:
	if not is_locked() or player == null:
		return
		
	var enemies := get_tree().get_nodes_in_group("enemies")
	var current_pos := current_target.global_position
	var best_candidate: Node2D = null
	var best_dist: float = 99999.0
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy == current_target:
			continue
		var enemy_node := enemy as Node2D
		if enemy_node:
			var pos: Vector2 = enemy_node.global_position
			var diff_x: float = pos.x - current_pos.x
			# direction < 0 -> target to the left; direction > 0 -> target to the right
			if (direction < 0 and diff_x < -10.0) or (direction > 0 and diff_x > 10.0):
				var dist := player.global_position.distance_to(pos)
				if dist <= lock_on_range and dist < best_dist:
					if _has_line_of_sight(player.global_position, pos):
						best_dist = dist
						best_candidate = enemy
						
	if best_candidate:
		current_target = best_candidate
		target_switched.emit(current_target)

var _occlusion_timer: float = 0.0

func update_targeting(player: CharacterBody2D, delta: float = 0.016) -> void:
	if not is_locked():
		_occlusion_timer = 0.0
		return
		
	# Check validity and health
	if "health_component" in current_target:
		var hc = current_target.health_component
		if hc and not hc.is_alive():
			clear_target()
			return
			
	var dist := player.global_position.distance_to(current_target.global_position)
	if dist > max_break_distance:
		clear_target()
		return
		
	if not _has_line_of_sight(player.global_position, current_target.global_position):
		_occlusion_timer += delta
		if _occlusion_timer >= 1.5:
			clear_target()
	else:
		_occlusion_timer = 0.0

func _find_best_target(player: CharacterBody2D, facing_dir: float) -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var player_pos := player.global_position
	var facing_vector := Vector2.RIGHT if facing_dir >= 0 else Vector2.LEFT
	
	var best_enemy: Node2D = null
	var best_score: float = -99999.0
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
			
		var enemy_pos: Vector2 = enemy.global_position
		var dist := player_pos.distance_to(enemy_pos)
		if dist > lock_on_range:
			continue
			
		if not _has_line_of_sight(player_pos, enemy_pos):
			continue
			
		var dir_to_enemy := (enemy_pos - player_pos).normalized()
		var dot := facing_vector.dot(dir_to_enemy)
		
		# Score prefers enemies in front (+dot * 100) and closer (-dist)
		var score := (dot * 120.0) - dist
		if score > best_score:
			best_score = score
			best_enemy = enemy
			
	return best_enemy

func _has_line_of_sight(from_pos: Vector2, to_pos: Vector2) -> bool:
	var space_state := get_viewport().find_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1) # Layer 1 = World
	var result := space_state.intersect_ray(query)
	return result.is_empty()
