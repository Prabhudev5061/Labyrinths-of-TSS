class_name LootTable
extends Resource

@export var dropped_armor: ArmorData = null
@export_range(0.0, 1.0) var drop_chance: float = 1.0
@export_range(0.0, 1.0) var worst_chance: float = 0.20
@export_range(0.0, 1.0) var good_chance: float = 0.60
@export_range(0.0, 1.0) var best_chance: float = 0.20
@export var xp_reward: int = 150

func roll_armor_drop() -> ArmorData:
	if dropped_armor == null:
		return null
	
	if randf() > drop_chance:
		return null
	
	var copy: ArmorData = dropped_armor.duplicate()
	var roll: float = randf()
	
	var threshold_worst: float = worst_chance
	var threshold_good: float = threshold_worst + good_chance
	
	if roll < threshold_worst:
		copy.quality = EquipmentQuality.Quality.WORST
	elif roll < threshold_good:
		copy.quality = EquipmentQuality.Quality.GOOD
	else:
		copy.quality = EquipmentQuality.Quality.BEST
		
	return copy
