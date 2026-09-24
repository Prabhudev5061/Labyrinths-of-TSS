class_name PlayerProjectile
extends Node2D

@export var lifetime: float = 3.0

var velocity: Vector2 = Vector2.ZERO
var damage: float = 20.0
var weapon_type: WeaponData.WeaponType = WeaponData.WeaponType.BOW

@onready var hitbox: HitboxComponent = $HitboxComponent

func setup(p_pos: Vector2, p_dir: Vector2, p_speed: float, p_damage: float, p_type: WeaponData.WeaponType) -> void:
	global_position = p_pos
	velocity = p_dir.normalized() * p_speed
	damage = p_damage
	weapon_type = p_type
	rotation = p_dir.angle()

func _ready() -> void:
	var timer := get_tree().create_timer(lifetime)
	timer.timeout.connect(queue_free)
	
	if hitbox:
		var attack := AttackData.new()
		attack.attack_type = AttackData.AttackType.PROJECTILE
		attack.damage = damage
		attack.is_parryable = true
		attack.knockback_force = 80.0
		hitbox.attack_data = attack
		hitbox.hit_landed.connect(_on_hit_landed)

func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	queue_redraw()

func _draw() -> void:
	match weapon_type:
		WeaponData.WeaponType.BOW:
			# Arrow
			draw_line(Vector2(-10, 0), Vector2(10, 0), Color(0.9, 0.8, 0.6), 2.0)
			draw_polygon([Vector2(10, 0), Vector2(5, -3), Vector2(5, 3)], [Color.DARK_GRAY])
		WeaponData.WeaponType.SNIPER:
			# High velocity bullet trace
			draw_line(Vector2(-14, 0), Vector2(14, 0), Color(1.0, 0.9, 0.2), 3.0)
		WeaponData.WeaponType.ARTHURS_GUNS:
			# Revolver bullet
			draw_circle(Vector2.ZERO, 3.0, Color(1.0, 0.8, 0.3))
			draw_line(Vector2(-6, 0), Vector2.ZERO, Color(1.0, 0.5, 0.1, 0.7), 2.0)

func _on_hit_landed(_target: HurtboxComponent, _data: AttackData) -> void:
	queue_free()
