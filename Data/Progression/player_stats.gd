class_name PlayerStats
extends Resource

signal stats_changed

@export var vitality: int = 10
@export var endurance: int = 10
@export var strength: int = 10
@export var intelligence: int = 10
@export var dexterity: int = 10

# Configurable balance tuning values
const BASE_HEALTH: float = 80.0
const HEALTH_PER_VITALITY: float = 10.0

const BASE_STAMINA: float = 70.0
const STAMINA_PER_ENDURANCE: float = 8.0

const BASE_STAT_LEVEL: int = 10
const MELEE_BONUS_PER_STRENGTH: float = 0.04 # +4% melee per Strength
const RANGED_BONUS_PER_DEXTERITY: float = 0.04 # +4% ranged per Dexterity
const TRADE_DISCOUNT_PER_INTEL: float = 0.02 # -2% cost per Intelligence

func get_max_health() -> float:
	return BASE_HEALTH + (vitality * HEALTH_PER_VITALITY)

func get_max_stamina() -> float:
	return BASE_STAMINA + (endurance * STAMINA_PER_ENDURANCE)

func get_melee_damage_modifier() -> float:
	return max(0.5, 1.0 + ((strength - BASE_STAT_LEVEL) * MELEE_BONUS_PER_STRENGTH))

func get_ranged_damage_modifier() -> float:
	return max(0.5, 1.0 + ((dexterity - BASE_STAT_LEVEL) * RANGED_BONUS_PER_DEXTERITY))

func get_trade_discount_multiplier() -> float:
	return clamp(1.0 - ((intelligence - BASE_STAT_LEVEL) * TRADE_DISCOUNT_PER_INTEL), 0.6, 1.2)

func get_stat_value(stat_name: String) -> int:
	match stat_name.to_lower():
		"vitality": return vitality
		"endurance": return endurance
		"strength": return strength
		"intelligence": return intelligence
		"dexterity": return dexterity
		_: return 0

func get_stat_upgrade_cost(stat_name: String) -> int:
	var current_val := get_stat_value(stat_name)
	# Centralized progressive formula: 50 base + current_level * 15
	return 50 + (current_val * 15)

func upgrade_stat(stat_name: String) -> bool:
	match stat_name.to_lower():
		"vitality":
			vitality += 1
		"endurance":
			endurance += 1
		"strength":
			strength += 1
		"intelligence":
			intelligence += 1
		"dexterity":
			dexterity += 1
		_:
			return false
			
	stats_changed.emit()
	return true

func to_dict() -> Dictionary:
	return {
		"vitality": vitality,
		"endurance": endurance,
		"strength": strength,
		"intelligence": intelligence,
		"dexterity": dexterity,
	}

func from_dict(d: Dictionary) -> void:
	if d.has("vitality"): vitality = int(d["vitality"])
	if d.has("endurance"): endurance = int(d["endurance"])
	if d.has("strength"): strength = int(d["strength"])
	if d.has("intelligence"): intelligence = int(d["intelligence"])
	if d.has("dexterity"): dexterity = int(d["dexterity"])
	stats_changed.emit()
