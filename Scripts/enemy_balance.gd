class_name EnemyBalance
extends Resource

@export_group("Global Multipliers")
@export var damage_multiplier: float = 1.0
@export var health_multiplier: float = 1.0
@export var heal_multiplier: float = 1.0

@export_group("Skeleton")
@export var skeleton_health: int = 80
@export var skeleton_damage: int = 18
@export var skeleton_heal: int = 8
@export var skeleton_orbs: int = 4

@export_group("Mushroom")
@export var mushroom_health: int = 50
@export var mushroom_damage: int = 14
@export var mushroom_heal: int = 6
@export var mushroom_orbs: int = 3

@export_group("JumpPadEnemy")
@export var jumppad_health: int = 30
@export var jumppad_damage: int = 15
@export var jumppad_heal: int = 6
@export var jumppad_orbs: int = 3

@export_group("Goblin Companion")
@export var goblin_health: int = 60
@export var goblin_damage: int = 12
@export var goblin_heal: int = 0
@export var goblin_orbs: int = 0

@export_group("FlyingEye Melee")
@export var flyingeye_melee_health: int = 40
@export var flyingeye_melee_damage: int = 16
@export var flyingeye_melee_heal: int = 5
@export var flyingeye_melee_orbs: int = 5

@export_group("FlyingEye Projectile")
@export var flyingeye_proj_health: int = 40
@export var flyingeye_proj_damage: int = 15
@export var flyingeye_proj_heal: int = 5
@export var flyingeye_proj_orbs: int = 5

static var _cached_default: Resource = null

static func get_default_balance() -> Resource:
	if _cached_default == null:
		if ResourceLoader.exists("res://Resources/enemy_balance.tres"):
			_cached_default = load("res://Resources/enemy_balance.tres")
		if _cached_default == null:
			_cached_default = (load("res://Scripts/enemy_balance.gd") as GDScript).new()
	return _cached_default

func get_enemy_stats(enemy_type: String) -> Dictionary:
	var base_hp: int = 50
	var base_dmg: int = 10
	var base_heal: int = 5
	var base_orbs: int = 5
	
	match enemy_type.to_lower():
		"skeleton":
			base_hp = skeleton_health
			base_dmg = skeleton_damage
			base_heal = skeleton_heal
			base_orbs = skeleton_orbs
		"mushroom":
			base_hp = mushroom_health
			base_dmg = mushroom_damage
			base_heal = mushroom_heal
			base_orbs = mushroom_orbs
		"jumppadenemy", "jump_pad_enemy":
			base_hp = jumppad_health
			base_dmg = jumppad_damage
			base_heal = jumppad_heal
			base_orbs = jumppad_orbs
		"goblin":
			base_hp = goblin_health
			base_dmg = goblin_damage
			base_heal = goblin_heal
			base_orbs = goblin_orbs
		"flyingeye", "flyingeye_melee", "flying_eye_melee":
			base_hp = flyingeye_melee_health
			base_dmg = flyingeye_melee_damage
			base_heal = flyingeye_melee_heal
			base_orbs = flyingeye_melee_orbs
		"flyingeye_projectile", "flying_eye_projectile":
			base_hp = flyingeye_proj_health
			base_dmg = flyingeye_proj_damage
			base_heal = flyingeye_proj_heal
			base_orbs = flyingeye_proj_orbs
	
	return {
		"max_health": maxi(1, int(round(float(base_hp) * health_multiplier))),
		"attack_damage": maxi(1, int(round(float(base_dmg) * damage_multiplier))),
		"heal_amount": maxi(0, int(round(float(base_heal) * heal_multiplier))),
		"orb_count": maxi(1, base_orbs) if base_heal > 0 else 0
	}
