extends Node2D

@export var rest_length: float = 25.0
@export var stiffness: float = 28.0
@export var damping: float = 2.5
@export var max_reach: float = 220.0

@onready var player: CharacterBody2D = get_parent()
@onready var ray: RayCast2D = $RayCast2D
@onready var rope: Line2D = $Line2D

var launched: bool = false
var target_block: Node2D = null
var target: Vector2 = Vector2.ZERO

var is_grappling: bool:
	get:
		return launched

func _ready() -> void:
	if rope:
		rope.hide()
		rope.clear_points()


func _physics_process(delta: float) -> void:
	# If parent player manages grapple coordination, let player drive it
	if player and "is_grappling" in player:
		return

	if Input.is_action_just_pressed("Grapple"):
		launch()
	elif Input.is_action_just_released("Grapple"):
		retract()

	if launched:
		handle_grapple(delta)


func launch() -> bool:
	if player == null or player.get("IsDead") == true:
		return false

	var best_target = find_valid_target()
	if best_target == null:
		return false

	target_block = best_target
	target = target_block.global_position
	launched = true

	# Set GrappleBlock animation to Grappled
	if target_block.has_method("set_grappled"):
		target_block.set_grappled(true)
	elif target_block.has_node("StaticBody2D/AnimatedSprite2D"):
		var spr = target_block.get_node("StaticBody2D/AnimatedSprite2D") as AnimatedSprite2D
		if spr and spr.sprite_frames:
			if spr.sprite_frames.has_animation("Grappled"):
				spr.play("Grappled")
			elif spr.sprite_frames.has_animation("grappled"):
				spr.play("grappled")

	# Set Player state and animation
	if player:
		if "is_grappling" in player:
			player.is_grappling = true

		if target.x < player.global_position.x:
			player.facing = 1
		elif target.x > player.global_position.x:
			player.facing = -1

		if player.Sprite:
			player.Sprite.flip_h = (player.facing > 0)
			if player.Sprite.sprite_frames:
				if player.Sprite.sprite_frames.has_animation("Grapple"):
					player.Sprite.play("Grapple")
				elif player.Sprite.sprite_frames.has_animation("grapple"):
					player.Sprite.play("grapple")

	if ray:
		ray.target_position = ray.to_local(target)

	update_rope()
	if rope:
		rope.show()

	return true


func retract() -> void:
	if not launched and target_block == null:
		return

	if target_block != null and is_instance_valid(target_block):
		if target_block.has_method("set_grappled"):
			target_block.set_grappled(false)
		elif target_block.has_node("StaticBody2D/AnimatedSprite2D"):
			var spr = target_block.get_node("StaticBody2D/AnimatedSprite2D") as AnimatedSprite2D
			if spr and spr.sprite_frames:
				if spr.sprite_frames.has_animation("Idle"):
					spr.play("Idle")
				elif spr.sprite_frames.has_animation("idle"):
					spr.play("idle")

	target_block = null
	launched = false

	if rope:
		rope.hide()
		rope.clear_points()

	if player and "is_grappling" in player:
		player.is_grappling = false


func handle_grapple(delta: float) -> void:
	if not launched or not is_instance_valid(target_block) or player == null:
		retract()
		return

	target = target_block.global_position
	var target_dir = player.global_position.direction_to(target)
	var target_dist = player.global_position.distance_to(target)

	var displacement = target_dist - rest_length
	var force = Vector2.ZERO

	if displacement > 0:
		var spring_force_magnitude = stiffness * displacement
		var spring_force = target_dir * spring_force_magnitude

		var vel_dot = player.velocity.dot(target_dir)
		var damping_force = -damping * vel_dot * target_dir

		force = spring_force + damping_force

	player.velocity += force * delta

	# Update facing direction towards block during grapple
	if abs(player.global_position.x - target.x) > 4.0:
		if target.x < player.global_position.x:
			player.facing = 1
		else:
			player.facing = -1
		if player.Sprite:
			player.Sprite.flip_h = (player.facing > 0)

	update_rope()


func update_rope() -> void:
	if not rope or not is_instance_valid(target_block):
		return
	var origin_local = ray.position if ray else Vector2.ZERO
	var target_local = to_local(target_block.global_position)
	if rope.get_point_count() < 2:
		rope.clear_points()
		rope.add_point(origin_local)
		rope.add_point(target_local)
	else:
		rope.set_point_position(0, origin_local)
		rope.set_point_position(1, target_local)


func find_valid_target() -> Node2D:
	if player == null:
		return null

	var tree = get_tree()
	if tree == null:
		return null

	var candidate_nodes = tree.get_nodes_in_group("grapple_block")
	var unique_blocks: Array[Node2D] = []

	for node in candidate_nodes:
		var block: Node2D = null
		if node is GrappleBlock:
			block = node
		elif node.owner is GrappleBlock:
			block = node.owner as Node2D
		elif node.get_parent() is GrappleBlock:
			block = node.get_parent() as Node2D
		elif node.name == "GrappleBlock" or (node.get_parent() and node.get_parent().name == "GrappleBlock"):
			block = node if node.name == "GrappleBlock" else node.get_parent() as Node2D

		if block != null and is_instance_valid(block) and not unique_blocks.has(block):
			unique_blocks.append(block)

	if unique_blocks.is_empty():
		return null

	var best_block: Node2D = null
	var best_dist: float = max_reach
	var player_pos: Vector2 = player.global_position

	for block in unique_blocks:
		var block_pos: Vector2 = block.global_position
		var dist: float = player_pos.distance_to(block_pos)
		if dist <= max_reach and dist < best_dist:
			if has_line_of_sight(player_pos, block_pos, block):
				best_dist = dist
				best_block = block

	return best_block


func has_line_of_sight(from_pos: Vector2, to_pos: Vector2, target_block_node: Node2D) -> bool:
	var world_2d = get_world_2d()
	if not world_2d:
		return true
	var space_state = world_2d.direct_space_state
	if not space_state:
		return true

	var query = PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1)
	var exclude: Array[RID] = []
	if player:
		exclude.append(player.get_rid())

	if target_block_node:
		if target_block_node is CollisionObject2D:
			exclude.append((target_block_node as CollisionObject2D).get_rid())
		for child in target_block_node.get_children():
			if child is CollisionObject2D:
				exclude.append((child as CollisionObject2D).get_rid())

	query.exclude = exclude
	var result = space_state.intersect_ray(query)
	return result.is_empty()
