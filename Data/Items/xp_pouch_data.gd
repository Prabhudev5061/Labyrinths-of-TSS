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

func get_icon() -> Texture2D:
	if icon:
		return icon
	var tier_name := "faint"
	match tier:
		PouchTier.FAINT: tier_name = "faint"
		PouchTier.LESSER: tier_name = "lesser"
		PouchTier.REFINED: tier_name = "refined"
		PouchTier.GREATER: tier_name = "greater"
		PouchTier.GRAND: tier_name = "grand"
	var path := "res://Assets/Props/XPPouches/pouch_%s.png" % tier_name
	if ResourceLoader.exists(path):
		return load(path)
	return null
