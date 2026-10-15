class_name FlyingEyeProjectile
extends CharacterBody2D

@export var speed: float = 160.0
@export var max_lifetime: float = 4.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hit_box: HitBox = $HitBox
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var direction: Vector2 = Vector2.RIGHT
var _lifetime: float = 0.0
var _is_exploding: bool = false
var _has_damaged_player: bool = false


func _ready() -> void:
	add_to_group("projectile")
	collision_layer = 0
	collision_mask = 1 # Collides with world walls/geometry and player
	
	if hit_box:
		hit_box.team = HitBox.Team.ENEMY
		hit_box.damage = 15
		hit_box.set_active(true)
		if not hit_box.hit_landed.is_connected(_on_hit_landed):
			hit_box.hit_landed.connect(_on_hit_landed)
	
	if sprite:
		if not sprite.animation_finished.is_connected(_on_animation_finished):
			sprite.animation_finished.connect(_on_animation_finished)
		# Move animation is used as the projectile travels to the player
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("Move"):
			sprite.play("Move")
	
	velocity = direction * speed
	rotation = direction.angle()


func setup(spawn_pos: Vector2, shoot_dir: Vector2, projectile_damage: int = 15) -> void:
	global_position = spawn_pos
	direction = shoot_dir.normalized()
	velocity = direction * speed
	rotation = direction.angle()
	if hit_box:
		hit_box.damage = projectile_damage
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Move"):
		sprite.play("Move")


func _physics_process(delta: float) -> void:
	if _is_exploding:
		return
	
	_lifetime += delta
	if _lifetime >= max_lifetime:
		_explode()
		return
	
	var collision = move_and_collide(velocity * delta)
	if collision != null:
		var collider = collision.get_collider()
		if collider != null and _is_player_target(collider):
			_on_hit_player(collider)
			return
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
	# HurtBox._on_area_entered has already called take_damage on target
	_has_damaged_player = true
	_on_hit_player(target)


func _on_hit_player(target: Node) -> void:
	if _is_exploding:
		return
	_is_exploding = true
	velocity = Vector2.ZERO
	
	# If triggered via physical collision and HurtBox has not damaged yet, apply damage once
	if not _has_damaged_player:
		_has_damaged_player = true
		if hit_box:
			hit_box.register_hit(target)
		if target != null and target.has_method("take_damage"):
			var hit_dir = (target.global_position - global_position).normalized()
			if hit_dir == Vector2.ZERO:
				hit_dir = direction
			var dmg = hit_box.damage if hit_box else 15
			target.take_damage(dmg, global_position, hit_dir)
	
	# Hitbox is immediately deactivated so explosion animation does not deal damage
	if hit_box:
		hit_box.set_active(false)
	
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	# Explosion animation is played when projectile reaches the player
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Explosion"):
		sprite.play("Explosion")
	else:
		queue_free()


func _explode() -> void:
	if _is_exploding:
		return
	_is_exploding = true
	velocity = Vector2.ZERO
	
	if hit_box:
		hit_box.set_active(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("Explosion"):
		sprite.play("Explosion")
	else:
		queue_free()


func _on_animation_finished() -> void:
	if sprite and sprite.animation == "Explosion":
		if hit_box:
			hit_box.set_active(false)
		queue_free()
