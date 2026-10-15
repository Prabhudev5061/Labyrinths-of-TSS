extends Node2D

# ============================================================
# PENDULUM SWING & SPRING TUNING PARAMETERS
# ============================================================
@export_group("Grapple Pendulum Physics")
@export var grapple_spring_strength: float = 350.0   # Radial spring stiffness holding rope length
@export var grapple_damping: float = 12.0            # Radial damping against stretch oscillations
@export var grapple_control_force: float = 650.0     # Tangential swing acceleration from A / D
@export var grapple_tangent_damping: float = 0.5     # Subtle air resistance along swing arc
@export var grapple_max_speed: float = 650.0         # Safety maximum velocity cap
@export var max_reach: float = 140.0                 # Maximum reach to anchor block (approx. 1.4x jump reach)
@export var min_rope_length: float = 20.0            # Minimum rope clamp distance

@onready var player: CharacterBody2D = get_parent()
@onready var ray: RayCast2D = $RayCast2D
@onready var rope: Line2D = $Line2D

var launched: bool = false
var target_block: Node2D = null
var target: Vector2 = Vector2.ZERO
var rope_length: float = 0.0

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
	# Store initial rope length as pendulum constraint distance
	var initial_dist = player.global_position.distance_to(target)
	rope_length = clampf(initial_dist, min_rope_length, max_reach)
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
	rope_length = 0.0

	if rope:
		rope.hide()
		rope.clear_points()

	if player and "is_grappling" in player:
		player.is_grappling = false


func handle_grapple(delta: float) -> void:
	if not launched or not is_instance_valid(target_block) or player == null:
		retract()
		return

	# Fixed anchor position
	target = target_block.global_position
	var to_player: Vector2 = player.global_position - target
	var current_dist: float = to_player.length()

	if current_dist < 0.001:
		to_player = Vector2(0.001, 0.001)
		current_dist = to_player.length()

	# Unit vector pointing outward from anchor to player
	var radial_dir: Vector2 = to_player / current_dist

	# Clockwise perpendicular tangent vector (points rightward when player is below anchor)
	var tangent_cw: Vector2 = Vector2(radial_dir.y, -radial_dir.x)

	# ------------------------------------------------------------
	# 1. RADIAL SPRING-DAMPER ROPE CONSTRAINT
	# ------------------------------------------------------------
	var stretch: float = current_dist - rope_length
	var radial_vel: float = player.velocity.dot(radial_dir) # Positive = stretching outward
	var radial_force: Vector2 = Vector2.ZERO

	if stretch > 0.0:
		var spring_force_mag: float = grapple_spring_strength * stretch
		var damp_force_mag: float = grapple_damping * radial_vel
		var inward_tension_mag: float = spring_force_mag + damp_force_mag
		if inward_tension_mag > 0.0:
			radial_force = -radial_dir * inward_tension_mag
		
		# Prevent outward radial drift when rope is taut
		if radial_vel > 0.0:
			player.velocity -= radial_dir * (radial_vel * minf(1.0, 15.0 * delta))
	else:
		# When within rope length, rope is slack: do NOT pull player into the block
		pass

	# ------------------------------------------------------------
	# 2. TANGENTIAL PLAYER INPUT ACCELERATION (A / D CONTROL)
	# ------------------------------------------------------------
	var swing_input: float = Input.get_axis("KeyLeft", "KeyRight")
	var tangent_force: Vector2 = Vector2.ZERO
	if absf(swing_input) > 0.05:
		tangent_force = tangent_cw * (swing_input * grapple_control_force)

	# ------------------------------------------------------------
	# 3. TANGENTIAL AIR RESISTANCE DAMPING
	# ------------------------------------------------------------
	var tangent_vel: float = player.velocity.dot(tangent_cw)
	var tangent_drag: Vector2 = -tangent_cw * (tangent_vel * grapple_tangent_damping)

	# ------------------------------------------------------------
	# 4. INTEGRATE ACCELERATIONS INTO VELOCITY
	# ------------------------------------------------------------
	player.velocity += (radial_force + tangent_force + tangent_drag) * delta

	# ------------------------------------------------------------
	# 5. VELOCITY CAP SAFETY
	# ------------------------------------------------------------
	var current_speed: float = player.velocity.length()
	if current_speed > grapple_max_speed:
		player.velocity = (player.velocity / current_speed) * grapple_max_speed

	# ------------------------------------------------------------
	# 6. FACING DIRECTION & SPRITE FLIP
	# ------------------------------------------------------------
	if absf(player.global_position.x - target.x) > 4.0:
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


# ============================================================
# TARGETING
# ============================================================


func find_valid_target() -> Node2D:
	if player == null:
		return null

	var tree = get_tree()
	if tree == null:
		return null

	var candidate_nodes = tree.get_nodes_in_group("grapple_block") + tree.get_nodes_in_group("enemy")
	var unique_targets: Array[Node2D] = []

	for node in candidate_nodes:
		var target_candidate: Node2D = null
		if node is GrappleBlock:
			target_candidate = node
		elif node.owner is GrappleBlock:
			target_candidate = node.owner as Node2D
		elif node.get_parent() is GrappleBlock:
			target_candidate = node.get_parent() as Node2D
		elif node.name == "GrappleBlock" or (node.get_parent() and node.get_parent().name == "GrappleBlock"):
			target_candidate = (node as Node2D) if node.name == "GrappleBlock" else (node.get_parent() as Node2D)
		elif node.is_in_group("enemy") or (node.get_parent() and node.get_parent().is_in_group("enemy")):
			if node is CharacterBody2D:
				target_candidate = node as Node2D
			elif node.get_node_or_null("JumpPadEnemy") is CharacterBody2D:
				target_candidate = node.get_node("JumpPadEnemy") as Node2D
			elif node is Node2D:
				target_candidate = node as Node2D

		if target_candidate != null and is_instance_valid(target_candidate):
			# Skip dead targets
			if target_candidate.get("IsDead") == true or (target_candidate.get_parent() and target_candidate.get_parent().get("IsDead") == true):
				continue
			if not unique_targets.has(target_candidate):
				unique_targets.append(target_candidate)

	if unique_targets.is_empty():
		return null

	var best_target: Node2D = null
	var best_dist: float = max_reach
	var player_pos: Vector2 = player.global_position

	for candidate in unique_targets:
		var cand_pos: Vector2 = candidate.global_position
		var dist: float = player_pos.distance_to(cand_pos)
		if dist <= max_reach and dist < best_dist:
			if has_line_of_sight(player_pos, cand_pos, candidate):
				best_dist = dist
				best_target = candidate

	return best_target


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
