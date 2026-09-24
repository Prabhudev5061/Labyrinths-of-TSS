class_name PlayerInventory
extends Node

signal inventory_updated
signal item_added(item: ItemData, count: int)
signal item_removed(item: ItemData, count: int)
signal item_used(item: ItemData)

var items: Array[InventoryItem] = []

func add_item(item: ItemData, count: int = 1) -> void:
	if item == null or count <= 0:
		return
		
	if item.is_stackable:
		var existing := find_inventory_item(item.id)
		if existing:
			existing.quantity += count
			item_added.emit(item, count)
			inventory_updated.emit()
			return
			
	var entry := InventoryItem.new(item, count)
	items.append(entry)
	item_added.emit(item, count)
	inventory_updated.emit()

func remove_item(item_id: String, count: int = 1) -> bool:
	for i in range(items.size()):
		var entry := items[i]
		if entry.item_data.id == item_id:
			if entry.quantity > count:
				entry.quantity -= count
				item_removed.emit(entry.item_data, count)
				inventory_updated.emit()
				return true
			else:
				var removed_item := entry.item_data
				var removed_count := entry.quantity
				items.remove_at(i)
				item_removed.emit(removed_item, removed_count)
				inventory_updated.emit()
				return true
	return false

func has_item(item_id: String, count: int = 1) -> bool:
	return get_item_count(item_id) >= count

func get_item_count(item_id: String) -> int:
	var total: int = 0
	for entry in items:
		if entry.item_data.id == item_id:
			total += entry.quantity
	return total

func find_inventory_item(item_id: String) -> InventoryItem:
	for entry in items:
		if entry.item_data.id == item_id:
			return entry
	return null

func get_all_items() -> Array[InventoryItem]:
	return items

func get_items_by_category(cat: ItemData.ItemCategory) -> Array[InventoryItem]:
	var result: Array[InventoryItem] = []
	for entry in items:
		if entry.item_data.item_category == cat:
			result.append(entry)
	return result

func use_item(item: ItemData, player: Node) -> bool:
	if item == null or not item.is_usable:
		return false
		
	if item.has_method("use_item"):
		var success: bool = item.use_item(player)
		if success:
			remove_item(item.id, 1)
			item_used.emit(item)
			return true
	return false

func get_save_data() -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for entry in items:
		var item_dict := {
			"id": entry.item_data.id,
			"quantity": entry.quantity,
			"category": entry.item_data.item_category,
		}
		if entry.item_data is WeaponData:
			item_dict["quality"] = (entry.item_data as WeaponData).quality
		elif entry.item_data is ArmorData:
			item_dict["quality"] = (entry.item_data as ArmorData).quality
		data.append(item_dict)
	return data
