class_name DamagePipeline
extends RefCounted

static func calculate_damage(weapon: WeaponData, attack_type: AttackData.AttackType, stats: PlayerStats = null, boss_modifier: float = 1.0) -> float:
	var base_dmg: float = weapon.base_damage if weapon else 20.0
	var quality_mult: float = EquipmentQuality.get_damage_multiplier(weapon.quality) if weapon else 1.0
	
	# Attribute scaling
	var stat_mult: float = 1.0
	if stats and weapon:
		if weapon.category == WeaponData.Category.MELEE:
			stat_mult = stats.get_melee_damage_modifier()
		elif weapon.category == WeaponData.Category.RANGED:
			stat_mult = stats.get_ranged_damage_modifier()
			
	# Attack type modifier
	var type_mult: float = 1.0
	match attack_type:
		AttackData.AttackType.NORMAL:
			type_mult = 1.0
		AttackData.AttackType.HEAVY:
			type_mult = 1.8
		AttackData.AttackType.STEALTH:
			type_mult = 3.0
		AttackData.AttackType.PLUNGING:
			type_mult = 2.2
		AttackData.AttackType.PROJECTILE:
			type_mult = 1.0
			
	return base_dmg * quality_mult * stat_mult * type_mult * boss_modifier
