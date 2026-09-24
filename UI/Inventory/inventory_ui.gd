class_name InventoryUI
extends CanvasLayer

signal closed
signal opened

@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var item_list: ItemList = $CenterContainer/PanelContainer/MainVBox/ContentHBox/LeftVBox/ItemList
@onready var category_tabs: HBoxContainer = $CenterContainer/PanelContainer/MainVBox/CategoryHBox

# Details pane
@onready var detail_name: Label = $CenterContainer/PanelContainer/MainVBox/ContentHBox/RightVBox/DetailName
@onready var detail_category: Label = $CenterContainer/PanelContainer/MainVBox/ContentHBox/RightVBox/DetailCategory
@onready var detail_stats: Label = $CenterContainer/PanelContainer/MainVBox/ContentHBox/RightVBox/DetailStats
@onready var detail_desc: Label = $CenterContainer/PanelContainer/MainVBox/ContentHBox/RightVBox/DetailDesc
@onready var action_button: Button = $CenterContainer/PanelContainer/MainVBox/ContentHBox/RightVBox/ActionButton
@onready var status_label: Label = $CenterContainer/PanelContainer/MainVBox/StatusLabel

# Loadout status
@onready var loadout_label: Label = $CenterContainer/PanelContainer/MainVBox/LoadoutLabel
@onready var close_button: Button = $CenterContainer/PanelContainer/MainVBox/BottomHBox/CloseButton

var player_ref: Node = null
var current_filter: int = -1 # -1 for All, 0=Weapons, 1=Armor, 2=Consumables, 3=Misc
var displayed_items: Array[InventoryItem] = []
var selected_item: InventoryItem = null

func _ready() -> void:
	visible = false
	if close_button:
		close_button.pressed.connect(close_inventory)
	if item_list:
		item_list.item_selected.connect(_on_item_selected)
	if action_button:
		action_button.pressed.connect(_on_action_button_pressed)
		action_button.visible = false
		
	_setup_category_buttons()

func _setup_category_buttons() -> void:
	if category_tabs == null:
		return
	var categories := [
		{"name": "All", "filter": -1},
		{"name": "Weapons", "filter": ItemData.ItemCategory.WEAPONS},
		{"name": "Armor", "filter": ItemData.ItemCategory.ARMOR},
		{"name": "Consumables", "filter": ItemData.ItemCategory.CONSUMABLES},
		{"name": "Items", "filter": ItemData.ItemCategory.MISC}
	]
	for child in category_tabs.get_children():
		child.queue_free()
		
	for cat in categories:
		var btn := Button.new()
		btn.text = cat["name"]
		btn.add_theme_font_size_override("font_size", 9)
		btn.custom_minimum_size = Vector2(70, 22)
		var f: int = cat["filter"]
		btn.pressed.connect(func(): _set_filter(f))
		category_tabs.add_child(btn)

func open_inventory(player: Node) -> void:
	player_ref = player
	visible = true
	opened.emit()
	_refresh_ui()

func close_inventory() -> void:
	visible = false
	selected_item = null
	closed.emit()

func toggle_inventory(player: Node) -> void:
	if visible:
		close_inventory()
	else:
		open_inventory(player)

func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("inventory") or event.is_action_pressed("ui_cancel")):
		close_inventory()
		get_viewport().set_input_as_handled()

func _set_filter(filter_id: int) -> void:
	current_filter = filter_id
	selected_item = null
	_refresh_ui()

func _refresh_ui() -> void:
	if player_ref == null or not ("inventory" in player_ref):
		return
		
	var inv: PlayerInventory = player_ref.inventory
	if inv == null:
		return
		
	_update_loadout_display()
	
	item_list.clear()
	displayed_items.clear()
	
	var raw_items: Array[InventoryItem] = []
	if current_filter == -1:
		raw_items = inv.get_all_items()
	else:
		raw_items = inv.get_items_by_category(current_filter as ItemData.ItemCategory)
		
	for entry in raw_items:
		displayed_items.append(entry)
		var label_str: String = entry.item_data.name
		if entry.quantity > 1:
			label_str += " x%d" % entry.quantity
			
		# Check if equipped
		if _is_item_equipped(entry.item_data):
			label_str = "[E] " + label_str
			
		item_list.add_item(label_str)
		
	_update_details_pane()

func _is_item_equipped(item: ItemData) -> bool:
	if player_ref == null:
		return false
	if item is WeaponData:
		if "equipped_melee_weapon" in player_ref and player_ref.equipped_melee_weapon == item:
			return true
		if "equipped_ranged_weapon" in player_ref and player_ref.equipped_ranged_weapon == item:
			return true
		if "current_weapon" in player_ref and player_ref.current_weapon == item:
			return true
	elif item is ArmorData:
		if "equipped_armor" in player_ref and player_ref.equipped_armor == item:
			return true
	return false

func _update_loadout_display() -> void:
	if loadout_label == null or player_ref == null:
		return
	var melee_name: String = "None"
	var ranged_name: String = "None"
	var armor_name: String = "None"
	
	if "equipped_melee_weapon" in player_ref and player_ref.equipped_melee_weapon:
		melee_name = player_ref.equipped_melee_weapon.name
	if "equipped_ranged_weapon" in player_ref and player_ref.equipped_ranged_weapon:
		ranged_name = player_ref.equipped_ranged_weapon.name
	if "equipped_armor" in player_ref and player_ref.equipped_armor:
		armor_name = player_ref.equipped_armor.name
		
	loadout_label.text = "Equipped: [Melee: %s]  [Ranged: %s]  [Armor: %s]" % [melee_name, ranged_name, armor_name]

func _on_item_selected(index: int) -> void:
	if index >= 0 and index < displayed_items.size():
		selected_item = displayed_items[index]
	else:
		selected_item = null
	_update_details_pane()

func _update_details_pane() -> void:
	if selected_item == null or selected_item.item_data == null:
		detail_name.text = "Select an Item"
		detail_category.text = ""
		detail_stats.text = ""
		detail_desc.text = "Choose an item from the inventory list to view its properties or equip/use it."
		action_button.visible = false
		return
		
	var item: ItemData = selected_item.item_data
	detail_name.text = item.name
	
	var cat_str := ""
	match item.item_category:
		ItemData.ItemCategory.WEAPONS: cat_str = "Weapon"
		ItemData.ItemCategory.ARMOR: cat_str = "Armor"
		ItemData.ItemCategory.CONSUMABLES: cat_str = "Consumable"
		ItemData.ItemCategory.MISC: cat_str = "General Item"
	detail_category.text = "Category: %s | Stack: %d" % [cat_str, selected_item.quantity]
	detail_desc.text = item.description
	
	var stats_text := ""
	if item is WeaponData:
		var w := item as WeaponData
		var cat_name := "Melee" if w.category == WeaponData.Category.MELEE else "Ranged"
		stats_text = "Type: %s | Base DMG: %.1f\nAtk Spd: %.2fs | Quality: %s" % [
			cat_name, w.base_damage, w.attack_speed, EquipmentQuality.get_quality_name(w.quality)
		]
		action_button.visible = true
		if _is_item_equipped(w):
			action_button.text = "Unequip"
		else:
			action_button.text = "Equip as %s" % cat_name
	elif item is ArmorData:
		var a := item as ArmorData
		stats_text = "Physical DEF: %.1f | Poise: %.1f\nQuality: %s" % [
			a.physical_defense, a.poise_armor, EquipmentQuality.get_quality_name(a.quality)
		]
		action_button.visible = true
		if _is_item_equipped(a):
			action_button.text = "Unequip"
		else:
			action_button.text = "Equip Armor"
	elif item is ConsumableData:
		var c := item as ConsumableData
		stats_text = "Restores: +%.0f HP, +%.0f Stamina" % [c.heal_amount, c.stamina_restore]
		action_button.visible = true
		action_button.text = "Consume / Use"
	else:
		action_button.visible = false
		
	detail_stats.text = stats_text

func _on_action_button_pressed() -> void:
	if selected_item == null or selected_item.item_data == null or player_ref == null:
		return
		
	var item: ItemData = selected_item.item_data
	if item is WeaponData:
		var w := item as WeaponData
		if _is_item_equipped(w):
			# Unequip if possible
			if player_ref.has_method("unequip_weapon"):
				player_ref.unequip_weapon(w)
		else:
			if player_ref.has_method("equip_weapon"):
				player_ref.equip_weapon(w)
		status_label.text = "Loadout updated: %s" % w.name
	elif item is ArmorData:
		var a := item as ArmorData
		if _is_item_equipped(a):
			if player_ref.has_method("unequip_armor"):
				player_ref.unequip_armor()
		else:
			if player_ref.has_method("equip_armor"):
				player_ref.equip_armor(a)
		status_label.text = "Equipped armor: %s" % a.name
	elif item is ConsumableData:
		var inv: PlayerInventory = player_ref.inventory
		if inv:
			if inv.use_item(item, player_ref):
				status_label.text = "Used %s." % item.name
			else:
				status_label.text = "Cannot use %s right now." % item.name
				
	_refresh_ui()
