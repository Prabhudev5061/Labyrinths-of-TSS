class_name ArmorData
extends ItemData

@export var armor_name: String = "VDIT Guard Armor":
	set(val):
		armor_name = val
		item_name = val

@export var quality: EquipmentQuality.Quality = EquipmentQuality.Quality.GOOD
@export var base_defense: float = 12.0
@export var poise: float = 20.0
@export var weight: float = 12.0
@export var stealth_modifier: float = 1.0 # 1.0 = normal, < 1.0 = quieter/stealthier

func _init() -> void:
	item_category = ItemCategory.ARMOR
	is_equippable = true
	is_usable = false
	if item_name.is_empty():
		item_name = armor_name

func get_display_name() -> String:
	return armor_name if not armor_name.is_empty() else id

func get_effective_defense() -> float:
	return base_defense * EquipmentQuality.get_defense_multiplier(quality)

func upgrade_quality() -> bool:
	if not EquipmentQuality.can_upgrade(quality):
		return false
	quality = EquipmentQuality.get_next_quality(quality)
	return true
