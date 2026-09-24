class_name TraderNPC
extends NPCBase

signal item_purchased(item: ItemData, cost: int)
signal item_sold(item: ItemData, payout: int)
signal trader_relocated(new_position: Vector2)

@export var trader_name: String = "Zephyr the Wandering Trader"
@export var stock_items: Array[TraderStockItem] = []
@export var level_hints: Array[TraderHintData] = []
@export var relocation_destinations: Array[Vector2] = []
@export var relocation_interval: float = 30.0
@export var wander_speed: float = 25.0
@export var wander_distance: float = 80.0

var spawn_position: Vector2 = Vector2.ZERO
var current_destination_index: int = 0
var relocation_timer: float = 30.0
var wander_direction: float = 1.0
var wander_timer: float = 0.0

var trader_ui_scene: PackedScene = preload("res://UI/HUD/trader_ui.tscn")
var trader_ui: Node = null

func _setup_npc() -> void:
	npc_name = trader_name
	prompt_message = "Trade with Zephyr"
	spawn_position = global_position
	relocation_timer = relocation_interval
	_load_default_stock()
	_load_default_hints()

func _load_default_stock() -> void:
	if stock_items.is_empty():
		var items_to_stock: Array[Dictionary] = [
			{"path": "res://Data/Items/healing_flask.tres", "price": 40, "stock": 5},
			{"path": "res://Data/Items/faint_xp_pouch.tres", "price": 60, "stock": 3},
			{"path": "res://Data/Items/lesser_xp_pouch.tres", "price": 120, "stock": 2},
			{"path": "res://Data/Weapons/bow.tres", "price": 180, "stock": 1},
			{"path": "res://Data/Equipment/basic_armor.tres", "price": 150, "stock": 1},
		]
		for data in items_to_stock:
			var path: String = data["path"]
			if ResourceLoader.exists(path):
				var res := load(path) as ItemData
				if res:
					var stock_entry := TraderStockItem.new()
					stock_entry.item = res
					stock_entry.custom_price = int(data["price"])
					stock_entry.stock = int(data["stock"])
					stock_items.append(stock_entry)

func _load_default_hints() -> void:
	if level_hints.is_empty():
		var hint_paths: Array[String] = [
			"res://Data/Trader/hint_warden.tres",
			"res://Data/Trader/hint_seer.tres",
			"res://Data/Trader/hint_forge.tres",
		]
		for path in hint_paths:
			if ResourceLoader.exists(path):
				var h := load(path) as TraderHintData
				if h and h.enabled:
					level_hints.append(h)

func _physics_process(delta: float) -> void:
	if is_interface_open or player_in_range:
		return
		
	_handle_wandering(delta)
	_handle_relocation_timer(delta)

func _handle_wandering(delta: float) -> void:
	wander_timer += delta
	if wander_timer >= 3.0:
		wander_timer = 0.0
		wander_direction *= -1.0
		queue_redraw()
		
	var offset: float = global_position.x - spawn_position.x
	if abs(offset) >= wander_distance and sign(offset) == wander_direction:
		wander_direction *= -1.0
		queue_redraw()
		
	global_position.x += wander_direction * wander_speed * delta

func _handle_relocation_timer(delta: float) -> void:
	if relocation_destinations.is_empty():
		return
		
	relocation_timer -= delta
	if relocation_timer <= 0.0:
		relocation_timer = relocation_interval
		relocate_to_next_destination()

func relocate_to_next_destination() -> void:
	if relocation_destinations.size() <= 1:
		return
		
	var available_indices: Array[int] = []
	for i in range(relocation_destinations.size()):
		if i != current_destination_index:
			available_indices.append(i)
			
	var next_idx: int = available_indices[randi() % available_indices.size()]
	current_destination_index = next_idx
	var new_pos: Vector2 = relocation_destinations[next_idx]
	global_position = new_pos
	spawn_position = new_pos
	wander_timer = 0.0
	trader_relocated.emit(new_pos)

func _on_interact(player: Player) -> void:
	if trader_ui == null:
		trader_ui = trader_ui_scene.instantiate()
		add_child(trader_ui)
		trader_ui.closed.connect(close_interface)
		
	trader_ui.open_trader(self, player)

func buy_item(player: Player, stock_index: int) -> Dictionary:
	if stock_index < 0 or stock_index >= stock_items.size():
		return {"success": false, "message": "Invalid stock selection"}
		
	var entry := stock_items[stock_index]
	if not entry.has_stock():
		return {"success": false, "message": "Item is out of stock!"}
		
	var discount := 1.0
	if player.player_stats:
		discount = player.player_stats.get_trade_discount_multiplier()
		
	var price := entry.get_final_price(discount)
	if player.spend_xp(price):
		entry.reduce_stock(1)
		player.inventory.add_item(entry.item, 1)
		item_purchased.emit(entry.item, price)
		return {"success": true, "message": "Purchased %s for %d XP" % [entry.item.get_display_name(), price], "cost": price}
	else:
		return {"success": false, "message": "Insufficient XP! (Need %d XP)" % price}

func sell_item(player: Player, item_id: String) -> Dictionary:
	if player == null or player.inventory == null:
		return {"success": false, "message": "Player inventory unavailable"}
		
	var inv_item := player.inventory.find_inventory_item(item_id)
	if inv_item == null or inv_item.quantity <= 0:
		return {"success": false, "message": "Item not found in inventory"}
		
	var item_data := inv_item.item_data
	
	# Guard: cannot sell currently equipped weapon or armor
	if player.current_weapon and player.current_weapon.id == item_id:
		return {"success": false, "message": "Cannot sell currently equipped weapon!"}
	if player.equipped_melee_weapon and player.equipped_melee_weapon.id == item_id:
		return {"success": false, "message": "Cannot sell equipped melee weapon!"}
	if player.equipped_ranged_weapon and player.equipped_ranged_weapon.id == item_id:
		return {"success": false, "message": "Cannot sell equipped ranged weapon!"}
	if player.current_armor and player.current_armor.id == item_id:
		return {"success": false, "message": "Cannot sell currently equipped armor!"}
		
	var payout := item_data.get_effective_sell_price()
	if player.inventory.remove_item(item_id, 1):
		player.add_xp(payout)
		item_sold.emit(item_data, payout)
		return {"success": true, "message": "Sold %s for %d XP" % [item_data.get_display_name(), payout], "payout": payout}
		
	return {"success": false, "message": "Failed to remove item from inventory"}

func get_next_hint() -> String:
	if level_hints.is_empty():
		_load_default_hints()
	if level_hints.is_empty():
		return "Keep your blade sharp and your wits sharper."
	var idx := randi() % level_hints.size()
	return level_hints[idx].hint_text

func _draw() -> void:
	if has_node("Sprite2D") or has_node("AnimatedSprite2D"):
		return
	var face_sign := 1.0 if wander_direction >= 0 else -1.0
	
	# Backpack
	draw_rect(Rect2(-face_sign * 14, -18, 7, 16), Color(0.35, 0.25, 0.15))
	# Blue/Green Merchant Robe
	draw_polygon([Vector2(-10, 14), Vector2(10, 14), Vector2(7, -16), Vector2(-7, -16)], [Color(0.18, 0.35, 0.45)])
	# Traveler's Wide Hood/Hat
	draw_polygon([Vector2(-14, -24), Vector2(14, -24), Vector2(0, -32)], [Color(0.5, 0.4, 0.25)])
	# Face / Eyes
	draw_circle(Vector2(face_sign * 2, -22), 2.0, Color(0.9, 0.8, 0.6))
	# Walking Stick
	draw_line(Vector2(face_sign * 12, 14), Vector2(face_sign * 12, -22), Color(0.4, 0.28, 0.16), 2.0)
