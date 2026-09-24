class_name TraderUI
extends CanvasLayer

signal closed

@onready var panel: PanelContainer = $CenterContainer/PanelContainer
@onready var title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var player_xp_label: Label = $CenterContainer/PanelContainer/VBoxContainer/PlayerXPLabel
@onready var discount_label: Label = $CenterContainer/PanelContainer/VBoxContainer/DiscountLabel

# Tabs
@onready var buy_tab_btn: Button = $CenterContainer/PanelContainer/VBoxContainer/TabContainer/BuyTabButton
@onready var sell_tab_btn: Button = $CenterContainer/PanelContainer/VBoxContainer/TabContainer/SellTabButton
@onready var hint_tab_btn: Button = $CenterContainer/PanelContainer/VBoxContainer/TabContainer/HintTabButton

# Content Views
@onready var buy_view: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/BuyView
@onready var buy_list_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/BuyView/ScrollContainer/BuyListContainer

@onready var sell_view: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/SellView
@onready var sell_list_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/SellView/ScrollContainer/SellListContainer

@onready var hint_view: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/HintView
@onready var hint_text_label: Label = $CenterContainer/PanelContainer/VBoxContainer/HintView/HintTextLabel
@onready var next_hint_button: Button = $CenterContainer/PanelContainer/VBoxContainer/HintView/NextHintButton

@onready var status_label: Label = $CenterContainer/PanelContainer/VBoxContainer/StatusLabel
@onready var close_button: Button = $CenterContainer/PanelContainer/VBoxContainer/CloseButton

var trader_ref: TraderNPC = null
var player_ref: Player = null
var active_mode: String = "buy"

func _ready() -> void:
	visible = false
	if buy_tab_btn:
		buy_tab_btn.pressed.connect(func(): _switch_mode("buy"))
	if sell_tab_btn:
		sell_tab_btn.pressed.connect(func(): _switch_mode("sell"))
	if hint_tab_btn:
		hint_tab_btn.pressed.connect(func(): _switch_mode("hint"))
	if next_hint_button:
		next_hint_button.pressed.connect(_on_next_hint_pressed)
	if close_button:
		close_button.pressed.connect(close_trader)

func open_trader(trader: TraderNPC, player: Player) -> void:
	trader_ref = trader
	player_ref = player
	visible = true
	_switch_mode("buy")
	_refresh_display()

func close_trader() -> void:
	visible = false
	closed.emit()

func _switch_mode(mode: String) -> void:
	active_mode = mode
	buy_view.visible = (mode == "buy")
	sell_view.visible = (mode == "sell")
	hint_view.visible = (mode == "hint")
	
	if mode == "buy":
		_populate_buy_list()
	elif mode == "sell":
		_populate_sell_list()
	elif mode == "hint":
		_display_hint()
		
	status_label.text = ""

func _refresh_display() -> void:
	if player_ref == null:
		return
		
	player_xp_label.text = "Your Available XP: %d" % player_ref.xp
	var discount := 1.0
	if player_ref.player_stats:
		discount = player_ref.player_stats.get_trade_discount_multiplier()
	var pct_off := int(round((1.0 - discount) * 100))
	if pct_off > 0:
		discount_label.text = "Barter Discount (Intel): -%d%%" % pct_off
		discount_label.visible = true
	else:
		discount_label.visible = false
		
	if active_mode == "buy":
		_populate_buy_list()
	elif active_mode == "sell":
		_populate_sell_list()

func _populate_buy_list() -> void:
	for child in buy_list_container.get_children():
		child.queue_free()
		
	if trader_ref == null or player_ref == null:
		return
		
	var discount := 1.0
	if player_ref.player_stats:
		discount = player_ref.player_stats.get_trade_discount_multiplier()
		
	for i in range(trader_ref.stock_items.size()):
		var entry := trader_ref.stock_items[i]
		if entry.item == null or not entry.is_available:
			continue
			
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		
		var name_lbl := Label.new()
		var stock_str := " (x%d)" % entry.stock if entry.stock >= 0 else ""
		name_lbl.text = "%s%s" % [entry.item.get_display_name(), stock_str]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(name_lbl)
		
		var price := entry.get_final_price(discount)
		var price_lbl := Label.new()
		price_lbl.text = "%d XP" % price
		price_lbl.add_theme_color_override("font_color", Color(0.6, 0.9, 0.4))
		price_lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(price_lbl)
		
		var buy_btn := Button.new()
		buy_btn.text = "Buy"
		buy_btn.custom_minimum_size = Vector2(50, 20)
		buy_btn.add_theme_font_size_override("font_size", 9)
		buy_btn.disabled = not entry.has_stock() or player_ref.xp < price
		buy_btn.pressed.connect(_on_buy_item_pressed.bind(i))
		row.add_child(buy_btn)
		
		buy_list_container.add_child(row)

func _populate_sell_list() -> void:
	for child in sell_list_container.get_children():
		child.queue_free()
		
	if player_ref == null or player_ref.inventory == null:
		return
		
	var items := player_ref.inventory.get_all_items()
	if items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Inventory is empty."
		empty_lbl.add_theme_font_size_override("font_size", 10)
		sell_list_container.add_child(empty_lbl)
		return
		
	for entry in items:
		var item := entry.item_data
		if item == null:
			continue
			
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		
		var is_equipped := false
		if player_ref.current_weapon and player_ref.current_weapon.id == item.id:
			is_equipped = true
		elif player_ref.equipped_melee_weapon and player_ref.equipped_melee_weapon.id == item.id:
			is_equipped = true
		elif player_ref.equipped_ranged_weapon and player_ref.equipped_ranged_weapon.id == item.id:
			is_equipped = true
		elif player_ref.current_armor and player_ref.current_armor.id == item.id:
			is_equipped = true
			
		var name_lbl := Label.new()
		var eq_str := " [Equipped]" if is_equipped else ""
		name_lbl.text = "%s (x%d)%s" % [item.get_display_name(), entry.quantity, eq_str]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 10)
		if is_equipped:
			name_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		row.add_child(name_lbl)
		
		var payout := item.get_effective_sell_price()
		var price_lbl := Label.new()
		price_lbl.text = "+%d XP" % payout
		price_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		price_lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(price_lbl)
		
		var sell_btn := Button.new()
		sell_btn.text = "Sell"
		sell_btn.custom_minimum_size = Vector2(50, 20)
		sell_btn.add_theme_font_size_override("font_size", 9)
		sell_btn.disabled = is_equipped
		sell_btn.pressed.connect(_on_sell_item_pressed.bind(item.id))
		row.add_child(sell_btn)
		
		sell_list_container.add_child(row)

func _on_buy_item_pressed(index: int) -> void:
	if trader_ref == null or player_ref == null:
		return
	var res := trader_ref.buy_item(player_ref, index)
	status_label.text = res.get("message", "")
	status_label.set("theme_override_colors/font_color", Color(0.4, 0.95, 0.4) if res.get("success", false) else Color(0.95, 0.4, 0.4))
	_refresh_display()

func _on_sell_item_pressed(item_id: String) -> void:
	if trader_ref == null or player_ref == null:
		return
	var res := trader_ref.sell_item(player_ref, item_id)
	status_label.text = res.get("message", "")
	status_label.set("theme_override_colors/font_color", Color(0.4, 0.95, 0.4) if res.get("success", false) else Color(0.95, 0.4, 0.4))
	_refresh_display()

func _display_hint() -> void:
	if trader_ref:
		hint_text_label.text = trader_ref.get_next_hint()

func _on_next_hint_pressed() -> void:
	_display_hint()
