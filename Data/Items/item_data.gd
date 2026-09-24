class_name ItemData
extends Resource

enum ItemCategory {
	WEAPONS,
	ARMOR,
	CONSUMABLES,
	MISC,
}

@export var id: String = ""
@export var item_name: String = ""
@export_multiline var description: String = ""
@export var item_category: ItemCategory = ItemCategory.MISC
@export var is_stackable: bool = false
@export var is_usable: bool = false
@export var is_equippable: bool = false
@export var max_stack: int = 99
@export var buy_price: int = 50
@export var sell_price: int = 25
@export var icon: Texture2D = null
@export var visual_texture: Texture2D = null

func get_display_name() -> String:
	return item_name if not item_name.is_empty() else id

func get_icon() -> Texture2D:
	if icon:
		return icon
	# Automatic lookup in Assets/
	var paths := [
		"res://Assets/Weapons/Icons/icon_%s.png" % id,
		"res://Assets/Armor/icon_%s.png" % id,
		"res://Assets/Props/XPPouches/pouch_%s.png" % id
	]
	for p in paths:
		if ResourceLoader.exists(p):
			return load(p)
	return null

func get_effective_buy_price(discount_mult: float = 1.0) -> int:
	return max(1, int(round(float(buy_price) * discount_mult)))

func get_effective_sell_price() -> int:
	return max(1, sell_price)
