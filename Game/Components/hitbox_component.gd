class_name HitboxComponent
extends Area2D

signal hit_landed(target: HurtboxComponent, attack_data: AttackData)

@export var attack_data: AttackData = null

func _ready() -> void:
	monitoring = true
	monitorable = true
	if attack_data == null:
		attack_data = AttackData.new()

func set_active(active: bool) -> void:
	monitoring = active
	monitorable = active
	for child in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.set_deferred("disabled", not active)

func report_hit(target: HurtboxComponent, data: AttackData) -> void:
	hit_landed.emit(target, data)
