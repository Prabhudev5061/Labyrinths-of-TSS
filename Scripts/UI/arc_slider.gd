class_name ArcSlider
extends Control

signal value_changed(val: float)
signal drag_ended(value_changed: bool)

@export_group("Range")
@export var min_value: float = 0.0:
	set(val):
		min_value = val
		queue_redraw()

@export var max_value: float = 1.0:
	set(val):
		max_value = val
		queue_redraw()

@export var step: float = 0.05
@export var ui_animations_enabled: bool = true

var _display_value: float = 1.0
var _display_tween: Tween

@export var value: float = 1.0:
	set(val):
		var clamped = clampf(val, min_value, max_value)
		if step > 0.0:
			clamped = snappedf(clamped, step)
		if not is_equal_approx(value, clamped):
			value = clamped
			if ui_animations_enabled and not is_dragging and is_inside_tree():
				if _display_tween and _display_tween.is_valid():
					_display_tween.kill()
				_display_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_display_tween.tween_property(self, "_display_value", value, 0.14)
				_display_tween.tween_callback(queue_redraw)
				_display_tween.set_loops(1)
				var step_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				step_tween.tween_method(func(_v): queue_redraw(), 0.0, 1.0, 0.14)
			else:
				_display_value = value
				queue_redraw()
			value_changed.emit(value)

@export_group("Arc Geometry")
@export var radius: float = 54.0:
	set(val):
		radius = val
		queue_redraw()

@export var track_width: float = 5.0:
	set(val):
		track_width = val
		queue_redraw()

@export var knob_radius: float = 6.0:
	set(val):
		knob_radius = val
		queue_redraw()

@export var start_angle_deg: float = 145.0:
	set(val):
		start_angle_deg = val
		queue_redraw()

@export var end_angle_deg: float = 35.0:
	set(val):
		end_angle_deg = val
		queue_redraw()

@export_group("Colors")
@export var track_color: Color = Color(0.24, 0.14, 0.09, 0.95):
	set(val):
		track_color = val
		queue_redraw()

@export var fill_color: Color = Color(0.96, 0.78, 0.35, 1.0):
	set(val):
		fill_color = val
		queue_redraw()

@export var knob_color: Color = Color(0.97, 0.92, 0.82, 1.0):
	set(val):
		knob_color = val
		queue_redraw()

@export var knob_outline_color: Color = Color(0.24, 0.14, 0.09, 1.0):
	set(val):
		knob_outline_color = val
		queue_redraw()

@export var knob_glow_color: Color = Color(1.0, 0.85, 0.45, 0.85):
	set(val):
		knob_glow_color = val
		queue_redraw()

@export var end_cap_color: Color = Color(0.18, 0.10, 0.06, 1.0):
	set(val):
		end_cap_color = val
		queue_redraw()

var is_dragging: bool = false
var is_hovered: bool = false
var _initial_drag_val: float = 1.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)


func _on_mouse_entered() -> void:
	is_hovered = true
	queue_redraw()


func _on_mouse_exited() -> void:
	if not has_focus():
		is_hovered = false
	queue_redraw()


func _on_focus_entered() -> void:
	is_hovered = true
	queue_redraw()


func _on_focus_exited() -> void:
	is_hovered = false
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var center = (size / 2.0).round()
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var dist = event.position.distance_to(center)
				var knob_pos = _get_knob_pos(center)
				var knob_dist = event.position.distance_to(knob_pos)
				if abs(dist - radius) <= track_width * 2.5 or knob_dist <= knob_radius * 2.0:
					grab_focus()
					is_dragging = true
					_initial_drag_val = value
					_set_value_from_pos(event.position, center)
					accept_event()
			else:
				if is_dragging:
					is_dragging = false
					drag_ended.emit(not is_equal_approx(value, _initial_drag_val))
					queue_redraw()
					accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			value += step
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			value -= step
			accept_event()
			
	elif event is InputEventMouseMotion:
		if is_dragging:
			_set_value_from_pos(event.position, center)
			accept_event()
		else:
			var knob_pos = _get_knob_pos(center)
			var hover_knob = event.position.distance_to(knob_pos) <= knob_radius * 1.8
			var hover_track = abs(event.position.distance_to(center) - radius) <= track_width * 1.5
			var new_hover = hover_knob or hover_track
			if new_hover != is_hovered:
				is_hovered = new_hover
				queue_redraw()

	elif event is InputEventKey and event.pressed:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_down") or event.keycode == KEY_LEFT or event.keycode == KEY_DOWN:
			value -= step
			drag_ended.emit(true)
			accept_event()
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_up") or event.keycode == KEY_RIGHT or event.keycode == KEY_UP:
			value += step
			drag_ended.emit(true)
			accept_event()


func _set_value_from_pos(pos: Vector2, center: Vector2) -> void:
	var dir = pos - center
	if dir.y <= 0:
		# Pointer is in upper half: clamp to left or right based on x
		if dir.x < 0:
			value = min_value
		else:
			value = max_value
		return
	
	var angle_rad = atan2(dir.y, dir.x)
	var deg = rad_to_deg(angle_rad) # between 0 and 180 degrees
	
	# Clamp angle to arc boundaries
	if deg > start_angle_deg:
		deg = start_angle_deg
	elif deg < end_angle_deg:
		deg = end_angle_deg
	
	var t = (deg - start_angle_deg) / (end_angle_deg - start_angle_deg)
	t = clampf(t, 0.0, 1.0)
	var target_val = lerp(min_value, max_value, t)
	value = target_val


func _get_knob_pos(center: Vector2) -> Vector2:
	var range_span = max_value - min_value
	var t = (_display_value - min_value) / range_span if range_span > 0.0 else 0.0
	var deg = lerp(start_angle_deg, end_angle_deg, t)
	var rad = deg_to_rad(deg)
	return center + Vector2(cos(rad), sin(rad)) * radius


func _draw() -> void:
	var center = (size / 2.0).round()
	
	# Sample points along the arc from bottom-left (t=0) to bottom-right (t=1)
	var segments = 40
	var track_points = PackedVector2Array()
	track_points.resize(segments + 1)
	
	for i in range(segments + 1):
		var t = float(i) / float(segments)
		var deg = lerp(start_angle_deg, end_angle_deg, t)
		var rad = deg_to_rad(deg)
		track_points[i] = center + Vector2(cos(rad), sin(rad)) * radius
	
	# 1. Dark track arc
	draw_polyline(track_points, track_color, track_width, false)
	
	# End-caps
	draw_circle(track_points[0], track_width / 2.0, end_cap_color)
	draw_circle(track_points[segments], track_width / 2.0, track_color)
	
	# 2. Lighter filled arc up to current value
	var range_span = max_value - min_value
	var current_t = (_display_value - min_value) / range_span if range_span > 0.0 else 0.0
	
	if current_t > 0.01:
		var fill_segments = max(1, int(round(segments * current_t)))
		var fill_points = PackedVector2Array()
		fill_points.resize(fill_segments + 1)
		
		for i in range(fill_segments + 1):
			var t = (float(i) / float(fill_segments)) * current_t
			var deg = lerp(start_angle_deg, end_angle_deg, t)
			var rad = deg_to_rad(deg)
			fill_points[i] = center + Vector2(cos(rad), sin(rad)) * radius
		
		draw_polyline(fill_points, fill_color, track_width, false)
		draw_circle(fill_points[0], track_width / 2.0, fill_color)
	
	# 3. Circular knob
	var knob_pos = _get_knob_pos(center)
	
	# Hover / Dragging glow ring
	if is_hovered or is_dragging or has_focus():
		draw_arc(knob_pos, knob_radius + 2.5, 0.0, TAU, 24, knob_glow_color, 1.5, false)
	
	# Dark outline ring
	draw_circle(knob_pos, knob_radius + 1.0, knob_outline_color)
	# Cream knob face
	draw_circle(knob_pos, knob_radius, knob_color)
	# Warm gold inner glint/core
	draw_circle(knob_pos, knob_radius * 0.45, Color(0.9, 0.76, 0.45, 1.0))
