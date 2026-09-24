class_name GrapplingHook
extends Node2D

signal grapple_connected(anchor: GrappleAnchor)
signal grapple_released(exit_velocity: Vector2)

@export var max_reach: float = 220.0
@export var pull_force: float = 650.0
@export var rope_stiffness: float = 12.0
@export var rope_color: Color = Color(0.85, 0.75, 0.5, 1.0)
@export var rope_width: float = 2.0

var connected_anchor: GrappleAnchor = null
var current_target_point: Vector2 = Vector2.ZERO
var is_attached: bool = false
var player_body: CharacterBody2D = null

func _ready() -> void:
	z_index = 4

func setup(player: CharacterBody2D) -> void:
	player_body = player

func _process(_delta: float) -> void:
	if is_attached:
		queue_redraw()

func _draw() -> void:
	if is_attached and is_instance_valid(connected_anchor):
		var local_start := Vector2.ZERO
		var local_end := to_local(connected_anchor.get_anchor_point())
		draw_line(local_start, local_end, rope_color, rope_width, true)
		draw_circle(local_end, 3.5, Color.GOLD)

func find_nearest_anchor(check_los: bool = true, candidate_anchors: Array = []) -> GrappleAnchor:
	if player_body == null:
		return null
		
	var anchors := candidate_anchors
	if anchors.is_empty():
		var tree := get_tree()
		if tree:
			anchors = tree.get_nodes_in_group("grapple_anchors")
	var best_anchor: GrappleAnchor = null
	var best_dist: float = max_reach
	var player_pos: Vector2 = player_body.global_position
	
	for node in anchors:
		if node is GrappleAnchor and node.is_active:
			var anchor_pos: Vector2 = node.get_anchor_point()
			var dist: float = player_pos.distance_to(anchor_pos)
			if dist <= max_reach and dist < best_dist:
				if not check_los or _has_line_of_sight(player_pos, anchor_pos):
					best_dist = dist
					best_anchor = node
					
	return best_anchor

func _has_line_of_sight(from_pos: Vector2, to_pos: Vector2) -> bool:
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1) # Layer 1 = World
	if player_body:
		query.exclude = [player_body.get_rid()]
	var result := space_state.intersect_ray(query)
	return result.is_empty()

func fire_hook() -> bool:
	if is_attached:
		release_hook()
		return false
		
	var anchor := find_nearest_anchor()
	if anchor:
		connected_anchor = anchor
		is_attached = true
		current_target_point = anchor.get_anchor_point()
		grapple_connected.emit(anchor)
		queue_redraw()
		return true
		
	return false

func apply_grapple_physics(delta: float) -> void:
	if not is_attached or not is_instance_valid(connected_anchor) or player_body == null:
		return
		
	var anchor_pos := connected_anchor.get_anchor_point()
	var to_anchor := anchor_pos - player_body.global_position
	var dist := to_anchor.length()
	
	if dist < 20.0:
		# Close enough, release hook
		release_hook()
		return
		
	var dir := to_anchor.normalized()
	# Apply physics pull force directly to player velocity
	var pull := dir * pull_force
	player_body.velocity = player_body.velocity.move_toward(pull, pull_force * rope_stiffness * delta)

func release_hook() -> void:
	if is_attached:
		is_attached = false
		var exit_vel := player_body.velocity if player_body else Vector2.ZERO
		connected_anchor = null
		grapple_released.emit(exit_vel)
		queue_redraw()
