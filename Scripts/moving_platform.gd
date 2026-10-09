@tool
class_name MovingPlatform
extends AnimatableBody2D

enum Axis { HORIZONTAL, VERTICAL }

@export_group("Movement Configuration")
@export var axis: Axis = Axis.HORIZONTAL:
	set(val):
		axis = val
		queue_redraw()

## Total distance traveled between extreme endpoints. The placed editor position is the exact midpoint.
@export var travel_distance: float = 100.0:
	set(val):
		travel_distance = maxf(0.0, val)
		queue_redraw()

## Movement speed in pixels per second during motion.
@export var speed: float = 50.0

## If greater than 0, overrides speed to enforce an exact full cycle duration in seconds.
@export var cycle_time: float = 0.0

## Pause duration in seconds at each extreme endpoint.
@export var end_pause: float = 0.5

## Phase offset (0.0 to 1.0) to allow multiple platforms to oscillate out of sync.
@export_range(0.0, 1.0) var phase_offset: float = 0.0

@export_group("Player Jump Auto-Fit")
## If true, automatically sizes travel_distance at _ready based on the player's actual jump physics.
@export var auto_fit_to_player_jump: bool = false

## Safety factor applied to player's maximum jump reach (e.g. 0.8 = 80% of max jump reach).
@export_range(0.1, 1.0) var jump_safety_margin: float = 0.8

@export_group("Debug")
## If true, renders the travel path in-game. (In editor, preview is always active).
@export var debug_draw: bool = false:
	set(val):
		debug_draw = val
		queue_redraw()

var _midpoint: Vector2 = Vector2.ZERO
var _time_elapsed: float = 0.0
var _initialized_midpoint: bool = false


func _ready() -> void:
	add_to_group("moving_platforms")
	sync_to_physics = true
	
	if not Engine.is_editor_hint():
		_midpoint = global_position
		_initialized_midpoint = true
		
		if auto_fit_to_player_jump:
			_apply_auto_fit()
		
		# Position platform according to initial phase offset
		global_position = _midpoint + _compute_offset(0.0)
	else:
		_midpoint = global_position
		_initialized_midpoint = true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		if global_position != _midpoint:
			_midpoint = global_position
			queue_redraw()
		return
	
	if not _initialized_midpoint:
		_midpoint = global_position
		_initialized_midpoint = true
	
	_time_elapsed += delta
	var offset = _compute_offset(_time_elapsed)
	global_position = _midpoint + offset


## Calculates current displacement offset from the midpoint based on elapsed time.
func _compute_offset(time: float) -> Vector2:
	var half_distance = travel_distance * 0.5
	if half_distance <= 0.001:
		return Vector2.ZERO
	
	var move_duration: float
	if cycle_time > 0.0:
		move_duration = maxf(0.1, (cycle_time - 2.0 * end_pause) * 0.5)
	else:
		move_duration = travel_distance / maxf(1.0, speed)
	
	var total_period = 2.0 * move_duration + 2.0 * end_pause
	if total_period <= 0.001:
		return Vector2.ZERO
	
	var effective_time = fmod(time + phase_offset * total_period, total_period)
	if effective_time < 0.0:
		effective_time += total_period
	
	var progress: float = 0.0 # -1.0 to +1.0 relative to midpoint
	
	if effective_time < move_duration:
		# Moving from -half to +half
		var t = effective_time / move_duration
		var eased = 0.5 * (1.0 - cos(PI * t)) # Smooth sinusoidal ease in/out
		progress = -1.0 + 2.0 * eased
	elif effective_time < move_duration + end_pause:
		# Paused at +half
		progress = 1.0
	elif effective_time < 2.0 * move_duration + end_pause:
		# Moving from +half to -half
		var t = (effective_time - move_duration - end_pause) / move_duration
		var eased = 0.5 * (1.0 - cos(PI * t))
		progress = 1.0 - 2.0 * eased
	else:
		# Paused at -half
		progress = -1.0
	
	var dir = Vector2.RIGHT if axis == Axis.HORIZONTAL else Vector2.DOWN
	return dir * (progress * half_distance)


## Instantly resets platform to initial state and initial phase position.
func reset() -> void:
	_time_elapsed = 0.0
	if _initialized_midpoint:
		global_position = _midpoint + _compute_offset(0.0)


## Computes player jump metrics from Player scene or runtime player node.
static func compute_player_jump_metrics(tree: SceneTree = null) -> Dictionary:
	var move_speed: float = 150.0
	var jump_vel: float = 300.0 # magnitude
	var gravity: float = 900.0
	
	# Attempt to read from runtime player instance
	if tree != null:
		var p = tree.get_first_node_in_group("player")
		if p != null and is_instance_valid(p):
			if "moveSpeed" in p: move_speed = float(p.moveSpeed)
			elif "RunSpeed" in p: move_speed = float(p.RunSpeed)
			if "JumpVelocity" in p: jump_vel = absf(float(p.JumpVelocity))
			if "Gravity" in p: gravity = float(p.Gravity)
	
	# Jump Apex: h = v^2 / (2 * g)
	var max_jump_height = (jump_vel * jump_vel) / (2.0 * gravity)
	# Air Time (rise + fall to same height): t = 2 * v / g
	var air_time = (2.0 * jump_vel) / gravity
	# Max Horizontal Reach: d = move_speed * air_time
	var max_horizontal_jump = move_speed * air_time
	
	return {
		"move_speed": move_speed,
		"jump_velocity": jump_vel,
		"gravity": gravity,
		"max_jump_height": max_jump_height,
		"air_time": air_time,
		"max_horizontal_jump": max_horizontal_jump
	}


func _apply_auto_fit() -> void:
	var current_tree: SceneTree = null
	if is_inside_tree():
		current_tree = get_tree()
	var metrics = compute_player_jump_metrics(current_tree)
	if axis == Axis.HORIZONTAL:
		var safe_reach = metrics["max_horizontal_jump"] * jump_safety_margin
		travel_distance = safe_reach
	else:
		var safe_height = metrics["max_jump_height"] * jump_safety_margin
		travel_distance = safe_height


func _draw() -> void:
	if not Engine.is_editor_hint() and not debug_draw:
		return
	
	var half_distance = travel_distance * 0.5
	var dir = Vector2.RIGHT if axis == Axis.HORIZONTAL else Vector2.DOWN
	var start_pt = -dir * half_distance
	var end_pt = dir * half_distance
	
	# Draw travel path line
	var line_color = Color(0.2, 0.8, 1.0, 0.8) if axis == Axis.HORIZONTAL else Color(1.0, 0.6, 0.2, 0.8)
	draw_line(start_pt, end_pt, line_color, 2.0)
	
	# Draw endpoint markers
	draw_circle(start_pt, 3.0, line_color)
	draw_circle(end_pt, 3.0, line_color)
	
	# Draw midpoint marker
	draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
