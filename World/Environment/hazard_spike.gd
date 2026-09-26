class_name HazardSpike
extends Area2D

@export var damage: float = 20.0

func _ready() -> void:
	collision_layer = 64 # Layer 7: Hazard
	collision_mask = 2   # Layer 2: Player
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		if body.has_node("HurtboxComponent"):
			var hurtbox = body.get_node("HurtboxComponent")
			var attack := AttackData.new()
			attack.attack_type = AttackData.AttackType.NORMAL
			attack.damage = damage
			attack.is_parryable = false
			hurtbox.receive_hit(attack)
