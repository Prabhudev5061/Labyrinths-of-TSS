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

func get_display_name() -> String:
	return item_name if not item_name.is_empty() else id
