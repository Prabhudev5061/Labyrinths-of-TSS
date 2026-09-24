class_name InventoryItem
extends RefCounted

var item_data: ItemData = null
var quantity: int = 1

func _init(p_item: ItemData = null, p_qty: int = 1) -> void:
	item_data = p_item
	quantity = max(1, p_qty)
