class_name FlyingEyeProjectile
extends CharacterBody2D

enum State { FLYING, EXPLODING }

@export_group("Flight & Combat")
@export var speed: float = 160.0
@export var max_lifetime: float = 4.0
@export var max_range: float = 600.0
@export var arm_time: float = 0.05
@export var damage: int = 15

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hit_box: HitBox = $HitBox
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var current_state: State = State.FLYING
var direction: Vector2 = Vector2.RIGHT
var source_node: Node2D = null

var _lifetime: float = 0.0
var _distance_traveled: float = 0.0
var _exploding: bool = false
var _has_damaged_player: bool = false
var _spawn_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("projectile")
	collision_layer = 0
	collision_mask = 1 # Collides with world geometry and player character bodies
	
	if source_node != null and is_instance_valid(source_node):
		add_collision_exception_with(source_node)
	
	if hit_box:
		hit_box.team = HitBox.Team.ENEMY
		hit_box.damage = damage
		hit_box.set_active(true)
		if not hit_box.hit_landed.is_connected(_on_hit_landed):
			hit_box.hit_landed.connect(_on_hit_landed)
	
	if sprite:
		if not sprite.animation_finished.is_connected(_on_animation_finished):
			sprite.animation_finished.connect(_on_animation_finished)
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("Move"):
			sprite.play("Move")
	
	_connect_to_player_signals()


func _connect_to_player_signals() -> void:
	if not is_inside_tree():
		return
	var tree = get_tree()
	if tree == null:
		return
	var player = tree.get_first_node_in_group("player")
	if player != null and is_instance_valid(player):
		if player.has_signal("died") and not player.died.is_connected(_on_player_died):
			player.died.connect(_on_player_died)


func _on_player_died(_is_void: bool = false) -> void:
	if not _exploding and current_state != State.EXPLODING:
		queue_free()


func setup(spawn_pos: Vector2, shoot_dir: Vector2, projectile_damage: int = 15, source: Node2D = null) -> void:
	global_position = spawn_pos
	_spawn_position = spawn_pos
	damage = projectile_damage
	source_node = source
	launch(shoot_dir, speed, projectile_damage, source)


func launch(shoot_dir: Vector2, proj_speed: float = 160.0, proj_damage: int = 15, source: Node2D = null) -> void:
	if shoot_dir != Vector2.ZERO and not is_nan(shoot_dir.x) and not is_nan(shoot_dir.y):
		direction = shoot_dir.normalized()
	else:
		direction = Vector2.RIGHT
	
	speed = proj_speed
	damage = proj_damage
	if source != null and is_instance_valid(source):
		source_node = source
		add_collision_exception_with(source)
	
	velocity = direction * speed
	rotation = direction.angle()
	
	if hit_box:
		hit_box.team = HitBox.Team.ENEMY
		hit_box.damage = damage
		hit_box.set_active(true)
	
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Move"):
		sprite.play("Move")


func _physics_process(delta: float) -> void:
	if _exploding or current_state == State.EXPLODING:
		return
	
	_lifetime += delta
	var move_step = velocity * delta
	_distance_traveled += move_step.length()
	
	# Lifetime or max range end: free quietly without explosion
	if _lifetime >= max_lifetime or _distance_traveled >= max_range:
		queue_free()
		return
	
	var collision = move_and_collide(move_step)
	if collision != null:
		var collider = collision.get_collider()
		if collider == null:
			return
		
		# Ignore collisions with the source eye
		if is_instance_valid(source_node) and collider == source_node:
			return
		
		# Ignore friendly enemies (enemy team projectiles do not hit enemies)
		if collider.is_in_group("enemy") and collider != source_node:
			return
		
		# Check if colliding with player
		if _is_player_target(collider):
			# If player is actively dodging with i-frames, projectile continues through
			if collider.get("is_dodge_invincible") == true:
				add_collision_exception_with(collider)
				return
			
			_on_hit_player(collider)
			return
		
		# Arm time: ignore wall/terrain contacts near spawn point during arm_time window
		if _lifetime < arm_time:
			if global_position.distance_to(_spawn_position) < 24.0:
				return
		
		# Hit wall/terrain: play explosion without damage
		_explode()


func _is_player_target(target: Node) -> bool:
	if target == null:
		return false
	if target.is_in_group("player") or target.name == "Player":
		return true
	if target.is_in_group("ally"):
		return true
	return false


func _on_hit_landed(target: Node) -> void:
	if _exploding or current_state == State.EXPLODING:
		return
	if target != null and target.is_in_group("enemy"):
		return
	_has_damaged_player = true
	_on_hit_player(target)


func _on_hit_player(target: Node) -> void:
	if _exploding or current_state == State.EXPLODING:
		return
	
	# If player is currently invincible from dodging, do not trigger explosion
	if target != null and is_instance_valid(target) and target.get("is_dodge_invincible") == true:
		return
	
	_exploding = true
	current_state = State.EXPLODING
	velocity = Vector2.ZERO
	
	# HitBox deactivated immediately via set_deferred so explosion deals no damage
	if hit_box:
		hit_box.set_active(false)
		hit_box.set_deferred("monitoring", false)
		hit_box.set_deferred("monitorable", false)
	
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	# Apply damage once if not already dealt by HurtBox
	if not _has_damaged_player:
		_has_damaged_player = true
		if hit_box:
			hit_box.register_hit(target)
		if target != null and is_instance_valid(target) and target.has_method("take_damage"):
			var hit_dir = (target.global_position - global_position).normalized()
			if hit_dir == Vector2.ZERO:
				hit_dir = direction
			var dmg = hit_box.damage if hit_box else damage
			target.take_damage(dmg, global_position, hit_dir)
	
	_play_explosion()


func _explode() -> void:
	if _exploding or current_state == State.EXPLODING:
		return
	_exploding = true
	current_state = State.EXPLODING
	velocity = Vector2.ZERO
	
	if hit_box:
		hit_box.set_active(false)
		hit_box.set_deferred("monitoring", false)
		hit_box.set_deferred("monitorable", false)
	
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	_play_explosion()


func _play_explosion() -> void:
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Explosion"):
		sprite.play("Explosion")
		# Failsafe timer to free node in case animation is missing, loops, or gets stuck
		var failsafe_duration = 0.8
		var tree = get_tree()
		if tree != null:
			tree.create_timer(failsafe_duration).timeout.connect(func():
				if is_instance_valid(self):
					queue_free()
			)
	else:
		queue_free()


func _on_animation_finished() -> void:
	if sprite and sprite.animation == "Explosion":
		if hit_box:
			hit_box.set_active(false)
		queue_free()
