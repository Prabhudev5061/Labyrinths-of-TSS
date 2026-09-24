class_name XPPouchData
extends ItemData

enum PouchTier {
	FAINT,
	LESSER,
	REFINED,
	GREATER,
	GRAND,
}

@export var tier: PouchTier = PouchTier.FAINT
@export var xp_value: int = 50
@export var tier_color: Color = Color(0.8, 0.8, 0.8, 1.0)

func _init() -> void:
	item_category = ItemCategory.CONSUMABLES
	is_stackable = true
	is_usable = true
	max_stack = 99

func use_item(player: Node) -> bool:
	if player and player.has_method("add_xp"):
		player.add_xp(xp_value)
		return true
	return false
