class_name PlayerCamera
extends Camera2D

@export var vertical_look_distance: float = 80.0
@export var camera_follow_speed: float = 6.0
@export var camera_look_speed: float = 4.0
@export var camera_return_speed: float = 5.0
@export var lock_on_framing_weight: float = 0.35 # 0.0 = only player, 1.0 = target

var target_node: Node2D = null
var current_vertical_offset: float = 0.0
var lock_on_target: Node2D = null

func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = camera_follow_speed

func _physics_process(delta: float) -> void:
	_handle_vertical_look(delta)
	_handle_target_framing(delta)

func _handle_vertical_look(delta: float) -> void:
	var target_offset: float = 0.0
	
	if Input.is_action_pressed("move_up"):
		target_offset = -vertical_look_distance
	elif Input.is_action_pressed("move_down"):
		target_offset = vertical_look_distance
		
	var speed: float = camera_look_speed if target_offset != 0.0 else camera_return_speed
	current_vertical_offset = move_toward(current_vertical_offset, target_offset, vertical_look_distance * speed * delta)
	offset.y = current_vertical_offset

func _handle_target_framing(delta: float) -> void:
	if lock_on_target != null and is_instance_valid(lock_on_target):
		var to_target: Vector2 = lock_on_target.global_position - global_position
		# Frame horizontally between player and locked enemy
		var desired_x_offset: float = clamp(to_target.x * lock_on_framing_weight, -80.0, 80.0)
		offset.x = move_toward(offset.x, desired_x_offset, 120.0 * delta)
	else:
		offset.x = move_toward(offset.x, 0.0, 160.0 * delta)

func set_lock_on_target(target: Node2D) -> void:
	lock_on_target = target
