class_name StealthComponent
extends Node

signal stealth_state_changed(is_stealthed: bool)

@export var crouch_visibility_multiplier: float = 0.35
@export var stand_visibility_multiplier: float = 1.0
@export var armor_modifier: float = 1.0

var is_crouching: bool = false:
	set(val):
		if is_crouching != val:
			is_crouching = val
			stealth_state_changed.emit(is_crouching)

func get_effective_visibility() -> float:
	var base := crouch_visibility_multiplier if is_crouching else stand_visibility_multiplier
	return base * armor_modifier

func calculate_detection_factor(watcher: Node2D, target: Node2D, vision_range: float, fov_angle_deg: float = 120.0) -> float:
	if watcher == null or target == null:
		return 0.0
	
	var to_target: Vector2 = target.global_position - watcher.global_position
	var dist: float = to_target.length()
	
	if dist > vision_range:
		return 0.0
	
	var facing_dir: Vector2 = Vector2.RIGHT if watcher.scale.x > 0 else Vector2.LEFT
	if "facing_direction" in watcher:
		facing_dir = Vector2.RIGHT if watcher.facing_direction > 0 else Vector2.LEFT
	
	var angle: float = rad_to_deg(facing_dir.angle_to(to_target.normalized()))
	if abs(angle) > fov_angle_deg * 0.5:
		# Behind or outside field of view: detection reduced dramatically
		return 0.05 * get_effective_visibility()
	
	# In front: distance attenuation * visibility profile
	var distance_factor: float = clamp(1.0 - (dist / vision_range), 0.1, 1.0)
	return distance_factor * get_effective_visibility()
