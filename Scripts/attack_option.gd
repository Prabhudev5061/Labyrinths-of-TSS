class_name AttackOption
extends Resource

@export var animation_name: String = ""
@export var weight: float = 1.0
@export var active_start: int = 0
@export var active_end: int = 0
@export var damage_multiplier: float = 1.0
@export var min_range: float = 0.0
@export var max_range: float = 0.0
@export var cooldown_after: float = 1.0

func _init(p_anim: String = "", p_weight: float = 1.0, p_start: int = 0, p_end: int = 0, p_dmg_mult: float = 1.0, p_min_r: float = 0.0, p_max_r: float = 0.0, p_cd: float = 1.0) -> void:
	animation_name = p_anim
	weight = p_weight
	active_start = p_start
	active_end = p_end
	damage_multiplier = p_dmg_mult
	min_range = p_min_r
	max_range = p_max_r
	cooldown_after = p_cd
