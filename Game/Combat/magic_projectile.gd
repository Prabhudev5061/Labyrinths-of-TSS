class_name MagicProjectile
extends Node2D

@export var speed: float = 200.0
@export var damage: float = 18.0
@export var lifetime: float = 4.0

var velocity: Vector2 = Vector2.ZERO
var is_reflected: bool = false
var origin_attacker: Node2D = null

@onready var hitbox: HitboxComponent = $HitboxComponent

func setup(p_pos: Vector2, p_dir: Vector2, p_attacker: Node2D = null) -> void:
	global_position = p_pos
	velocity = p_dir.normalized() * speed
	origin_attacker = p_attacker
	rotation = p_dir.angle()

func _ensure_hitbox() -> void:
	if hitbox == null and has_node("HitboxComponent"):
		hitbox = $HitboxComponent
	if hitbox and hitbox.attack_data == null:
		var attack := AttackData.new()
		attack.attack_type = AttackData.AttackType.PROJECTILE
		attack.damage = damage
		attack.is_parryable = true
		attack.reflect_projectile = true
		attack.reflection_damage_multiplier = 2.0
		attack.attacker = origin_attacker
		hitbox.attack_data = attack
		if not hitbox.hit_landed.is_connected(_on_hit_landed):
			hitbox.hit_landed.connect(_on_hit_landed)

func _ready() -> void:
	if get_tree():
		var timer := get_tree().create_timer(lifetime)
		timer.timeout.connect(queue_free)
	_ensure_hitbox()

func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	queue_redraw()

func _draw() -> void:
	var color := Color(0.2, 0.9, 1.0) if is_reflected else Color(0.9, 0.2, 0.9)
	draw_circle(Vector2.ZERO, 6.0, color)
	draw_circle(Vector2.ZERO, 3.5, Color.WHITE)

func reflect(reflector: Node2D) -> void:
	is_reflected = true
	_ensure_hitbox()
	# Swap collision to Player Attack (layer 4 = bit 8), mask Enemy (layer 3 = bit 4)
	if hitbox:
		hitbox.collision_layer = 8
		hitbox.collision_mask = 4
		if hitbox.attack_data:
			hitbox.attack_data.damage *= 2.0
			hitbox.attack_data.attacker = reflector
		
	# Redirect velocity back toward origin attacker if alive, or reverse direction
	if origin_attacker and is_instance_valid(origin_attacker):
		var to_attacker := (origin_attacker.global_position - global_position).normalized()
		velocity = to_attacker * (speed * 1.5)
	else:
		velocity = -velocity * 1.5
	rotation = velocity.angle()

func _on_hit_landed(_target: HurtboxComponent, _data: AttackData) -> void:
	queue_free()
