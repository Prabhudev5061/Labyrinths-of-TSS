class_name WeaponData
extends ItemData

enum Category {
	MELEE,
	RANGED,
}

enum WeaponType {
	SWORD,
	HALBERD,
	WHIP,
	BOW,
	SNIPER,
	ARTHURS_GUNS,
}

@export var weapon_name: String = "Broadsword":
	set(val):
		weapon_name = val
		item_name = val

@export var category: Category = Category.MELEE
@export var weapon_type: WeaponType = WeaponType.SWORD
@export var quality: EquipmentQuality.Quality = EquipmentQuality.Quality.GOOD
@export var base_damage: float = 25.0
@export var attack_speed: float = 1.0 # multiplier, higher = faster
@export var range_reach: float = 40.0
@export var stagger_rating: float = 0.4 # seconds of enemy stagger
@export var stamina_cost: float = 15.0
@export var two_handed: bool = false
@export var projectile_speed: float = 450.0
@export var dual_wield: bool = false

func _init() -> void:
	item_category = ItemCategory.WEAPONS
	is_equippable = true
	is_usable = false
	if item_name.is_empty():
		item_name = weapon_name

func get_display_name() -> String:
	return weapon_name if not weapon_name.is_empty() else id

func get_effective_damage() -> float:
	return base_damage * EquipmentQuality.get_damage_multiplier(quality)

func get_effective_stagger() -> float:
	return stagger_rating * EquipmentQuality.get_damage_multiplier(quality)

func upgrade_quality() -> bool:
	if not EquipmentQuality.can_upgrade(quality):
		return false
	quality = EquipmentQuality.get_next_quality(quality)
	return true

func get_visual_texture() -> Texture2D:
	if visual_texture:
		return visual_texture
	var path := "res://Assets/Weapons/Visuals/weapon_%s.png" % id
	if ResourceLoader.exists(path):
		return load(path)
	return null
