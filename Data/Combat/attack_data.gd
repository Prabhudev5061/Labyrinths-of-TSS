class_name AttackData
extends Resource

enum AttackType {
	NORMAL,
	HEAVY,
	STEALTH,
	PLUNGING,
	PROJECTILE,
}

@export var attack_type: AttackType = AttackType.NORMAL
@export var damage: float = 20.0
@export var knockback_force: float = 120.0
@export var stagger_duration: float = 0.4
@export var is_parryable: bool = true
@export var counter_multiplier: float = 1.5
@export var reflect_projectile: bool = false
@export var reflection_damage_multiplier: float = 2.0
var attacker: Node2D = null

func duplicate_data() -> AttackData:
	var copy: AttackData = AttackData.new()
	copy.attack_type = attack_type
	copy.damage = damage
	copy.knockback_force = knockback_force
	copy.stagger_duration = stagger_duration
	copy.is_parryable = is_parryable
	copy.counter_multiplier = counter_multiplier
	copy.reflect_projectile = reflect_projectile
	copy.reflection_damage_multiplier = reflection_damage_multiplier
	copy.attacker = attacker
	return copy
