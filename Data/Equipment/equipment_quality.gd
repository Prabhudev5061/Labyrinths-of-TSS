class_name EquipmentQuality
extends RefCounted

enum Quality {
	WORST = 0,
	GOOD = 1,
	BEST = 2,
}

static func get_quality_name(quality: Quality) -> String:
	match quality:
		Quality.WORST:
			return "Worst"
		Quality.GOOD:
			return "Good"
		Quality.BEST:
			return "Best"
		_:
			return "Standard"

static func get_damage_multiplier(quality: Quality) -> float:
	match quality:
		Quality.WORST:
			return 0.75
		Quality.GOOD:
			return 1.0
		Quality.BEST:
			return 1.35
		_:
			return 1.0

static func get_defense_multiplier(quality: Quality) -> float:
	match quality:
		Quality.WORST:
			return 0.75
		Quality.GOOD:
			return 1.0
		Quality.BEST:
			return 1.35
		_:
			return 1.0

static func get_upgrade_cost(quality: Quality) -> int:
	match quality:
		Quality.WORST:
			return 100
		Quality.GOOD:
			return 300
		Quality.BEST:
			return -1 # Max upgrade level reached
		_:
			return -1

static func can_upgrade(quality: Quality) -> bool:
	return quality == Quality.WORST or quality == Quality.GOOD

static func get_next_quality(quality: Quality) -> Quality:
	match quality:
		Quality.WORST:
			return Quality.GOOD
		Quality.GOOD:
			return Quality.BEST
		_:
			return Quality.BEST
