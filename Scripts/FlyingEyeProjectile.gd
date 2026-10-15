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


func _ready() -> void:
	add_to_group("projectile")
	collision_layer = 0
	collision_mask = 1 # Collides with world walls/geometry
	
	if hit_box:
		hit_box.team = HitBox.Team.ENEMY
		hit_box.damage = 15
		hit_box.set_active(true)
		if not hit_box.hit_landed.is_connected(_on_hit_landed):
			hit_box.hit_landed.connect(_on_hit_landed)
	
	if sprite:
		if not sprite.animation_finished.is_connected(_on_animation_finished):
			sprite.animation_finished.connect(_on_animation_finished)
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


func _physics_process(delta: float) -> void:
	if _is_exploding:
		return
	
	_lifetime += delta
	if _lifetime >= max_lifetime:
		_explode()
		return
	
	var collision = move_and_collide(velocity * delta)
	if collision != null:
		_explode()


func _on_hit_landed(_target: Node) -> void:
	_explode()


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
		queue_free()
