@tool
class_name MovingPlatform
extends AnimatableBody2D

enum Axis { HORIZONTAL, VERTICAL }
enum Direction { RIGHT = 0, LEFT = 1, UP = 2, DOWN = 3 }

@export_group("Movement Configuration")
@export var axis: Axis = Axis.HORIZONTAL:
	set(val):
		axis = val
		queue_redraw()

## Direction of travel starting from the placed position.
## For HORIZONTAL: RIGHT (default) or LEFT.
## For VERTICAL: UP (default) or DOWN.
@export var direction: Direction = Direction.RIGHT:
	set(val):
		direction = val
		queue_redraw()

## Total distance traveled between the placed START position and the END position.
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

@export_group("Editor Preview")
## Color used for the START marker and start ghost outline.
@export var preview_start_color: Color = Color(0.2, 0.9, 0.3, 0.85):
	set(val):
		preview_start_color = val
		queue_redraw()

## Color used for the END marker, path arrowheads, and end ghost outline.
@export var preview_end_color: Color = Color(0.95, 0.25, 0.25, 0.85):
	set(val):
		preview_end_color = val
		queue_redraw()

## If true, draws START, END, and distance labels in the editor and debug view.
@export var show_preview_labels: bool = true:
	set(val):
		show_preview_labels = val
		queue_redraw()

@export_group("Debug")
## If true, renders the travel path in-game. (In editor, preview is always active).
@export var debug_draw: bool = false:
	set(val):
		debug_draw = val
		queue_redraw()

var _start_position: Vector2 = Vector2.ZERO
var _time_elapsed: float = 0.0
var _initialized_start: bool = false


func _ready() -> void:
	add_to_group("moving_platforms")
	sync_to_physics = true
	
	if not Engine.is_editor_hint():
		_start_position = global_position
		_initialized_start = true
		
		if auto_fit_to_player_jump:
			_apply_auto_fit()
		
		# Position platform according to initial phase offset
		global_position = _start_position + _compute_offset(0.0)
	else:
		_start_position = global_position
		_initialized_start = true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		if global_position != _start_position:
			_start_position = global_position
			queue_redraw()
		return
	
	if not _initialized_start:
		_start_position = global_position
		_initialized_start = true
	
	_time_elapsed += delta
	var offset = _compute_offset(_time_elapsed)
	global_position = _start_position + offset


## Returns the normalized movement vector based on axis and direction.
func get_travel_vector() -> Vector2:
	if axis == Axis.HORIZONTAL:
		return Vector2.LEFT if direction == Direction.LEFT else Vector2.RIGHT
	else:
		return Vector2.DOWN if direction == Direction.DOWN else Vector2.UP


## Calculates current displacement offset from the START position based on elapsed time.
func _compute_offset(time: float) -> Vector2:
	if travel_distance <= 0.001:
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
	
	var progress: float = 0.0 # 0.0 at START, 1.0 at END
	
	if effective_time < move_duration:
		# Moving from START (0.0) to END (1.0)
		var t = effective_time / move_duration
		progress = 0.5 * (1.0 - cos(PI * t)) # Smooth sinusoidal ease in/out
	elif effective_time < move_duration + end_pause:
		# Paused at END
		progress = 1.0
	elif effective_time < 2.0 * move_duration + end_pause:
		# Moving from END (1.0) back to START (0.0)
		var t = (effective_time - move_duration - end_pause) / move_duration
		progress = 1.0 - 0.5 * (1.0 - cos(PI * t))
	else:
		# Paused at START
		progress = 0.0
	
	return get_travel_vector() * (progress * travel_distance)


## Instantly resets platform to initial state and initial phase position.
func reset() -> void:
	_time_elapsed = 0.0
	if _initialized_start:
		global_position = _start_position + _compute_offset(0.0)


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
	
	var travel_vec = get_travel_vector()
	var travel_disp = travel_vec * travel_distance
	
	# Local space anchor: in editor platform is at rest position; in-game adjust for motion
	var local_rest = Vector2.ZERO
	if not Engine.is_editor_hint() and _initialized_start:
		local_rest = _start_position - global_position
	
	var start_pt = local_rest
	var end_pt = local_rest + travel_disp
	
	# 1. Draw collision ghost outlines at START and END
	var col_rect = _get_collision_rect()
	var start_rect = Rect2(start_pt + col_rect.position, col_rect.size)
	var end_rect = Rect2(end_pt + col_rect.position, col_rect.size)
	
	draw_rect(start_rect, preview_start_color * Color(1, 1, 1, 0.4), false, 1.5)
	draw_rect(end_rect, preview_end_color * Color(1, 1, 1, 0.4), false, 1.5)
	
	# 2. Draw path line with travel direction color
	var path_color = Color(0.2, 0.8, 1.0, 0.85) if axis == Axis.HORIZONTAL else Color(1.0, 0.65, 0.2, 0.85)
	draw_line(start_pt, end_pt, path_color, 2.0)
	
	# 3. Arrowheads at END pointing in travel direction
	if travel_distance > 10.0:
		var arrow_size: float = 6.0
		var back_dir = -travel_vec
		var normal = Vector2(-back_dir.y, back_dir.x)
		var p1 = end_pt + (back_dir * arrow_size) + (normal * arrow_size * 0.6)
		var p2 = end_pt + (back_dir * arrow_size) - (normal * arrow_size * 0.6)
		draw_line(end_pt, p1, preview_end_color, 2.0)
		draw_line(end_pt, p2, preview_end_color, 2.0)
	
	# 4. START and END circular markers
	draw_circle(start_pt, 4.0, preview_start_color)
	draw_circle(end_pt, 4.0, preview_end_color)
	
	# 5. Labels (START, END, distance in px)
	if show_preview_labels:
		var font = ThemeDB.fallback_font
		if font != null:
			var label_offset_y = -8.0 if travel_vec.y >= 0.0 else 16.0
			draw_string(font, start_pt + Vector2(-16, label_offset_y), "START", HORIZONTAL_ALIGNMENT_CENTER, 32, 10, preview_start_color)
			draw_string(font, end_pt + Vector2(-16, label_offset_y), "END", HORIZONTAL_ALIGNMENT_CENTER, 32, 10, preview_end_color)
			
			var mid_pt = (start_pt + end_pt) * 0.5
			var dist_text = str(roundi(travel_distance)) + " px"
			var dist_offset = Vector2(8, 4) if axis == Axis.VERTICAL else Vector2(-25, 14)
			draw_string(font, mid_pt + dist_offset, dist_text, HORIZONTAL_ALIGNMENT_CENTER, 50, 10, Color(1, 1, 1, 0.95))


func _get_collision_rect() -> Rect2:
	for child in get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			var cs = child as CollisionShape2D
			var rect_shape = cs.shape as RectangleShape2D
			var s = rect_shape.size
			return Rect2(cs.position - s * 0.5, s)
	return Rect2(-24, -4, 48, 8)
