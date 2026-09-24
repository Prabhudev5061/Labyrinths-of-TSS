class_name ShrineUI
extends CanvasLayer

signal closed

@onready var title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var xp_label: Label = $CenterContainer/PanelContainer/VBoxContainer/XPLabel
@onready var status_label: Label = $CenterContainer/PanelContainer/VBoxContainer/StatusLabel
@onready var stats_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/StatsContainer
@onready var rest_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ActionsRow/RestButton
@onready var leave_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ActionsRow/LeaveButton

var player_ref: Node = null
var current_shrine: Node = null
var stat_buttons: Dictionary = {}

func _ready() -> void:
	visible = false
	if rest_button:
		rest_button.pressed.connect(_on_rest_pressed)
	if leave_button:
		leave_button.pressed.connect(close_shrine)

func open_shrine(player: Node, shrine: Node = null) -> void:
	player_ref = player
	current_shrine = shrine
	visible = true
	_refresh_display()

func close_shrine() -> void:
	visible = false
	closed.emit()

func _refresh_display() -> void:
	if player_ref == null or not ("player_stats" in player_ref):
		return
		
	var stats: PlayerStats = player_ref.player_stats
	var player_xp: int = player_ref.xp
	
	if xp_label == null:
		xp_label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/XPLabel")
	if stats_container == null:
		stats_container = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/StatsContainer")
	if status_label == null:
		status_label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/StatusLabel")
		
	if xp_label:
		xp_label.text = "Available XP: %d" % player_xp
		
	if stats_container:
		# Clear previous rows in container
		for child in stats_container.get_children():
			child.queue_free()
		stat_buttons.clear()
		
		var stat_keys := ["vitality", "endurance", "strength", "intelligence", "dexterity"]
		for stat_name in stat_keys:
			var row := _create_stat_row(stat_name, stats, player_xp)
			stats_container.add_child(row)

func _create_stat_row(stat_name: String, stats: PlayerStats, player_xp: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	
	var cur_val: int = stats.get_stat_value(stat_name)
	var cost: int = stats.get_stat_upgrade_cost(stat_name)
	
	var desc := _get_stat_description(stat_name, stats)
	
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 9)
	label.text = "%s: %d\n(%s) | Cost: %d XP" % [stat_name.capitalize(), cur_val, desc, cost]
	row.add_child(label)
	
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(85, 24)
	btn.add_theme_font_size_override("font_size", 9)
	btn.text = "+ Upgrade"
	btn.disabled = (player_xp < cost)
	btn.pressed.connect(func(): _on_upgrade_stat(stat_name, cost))
	row.add_child(btn)
	stat_buttons[stat_name] = btn
	
	return row

func _get_stat_description(stat_name: String, stats: PlayerStats) -> String:
	match stat_name:
		"vitality":
			return "Max HP: %.0f -> %.0f" % [stats.get_max_health(), stats.get_max_health() + PlayerStats.HEALTH_PER_VITALITY]
		"endurance":
			return "Max Stamina: %.0f -> %.0f" % [stats.get_max_stamina(), stats.get_max_stamina() + PlayerStats.STAMINA_PER_ENDURANCE]
		"strength":
			var cur_bonus := (stats.get_melee_damage_modifier() - 1.0) * 100.0
			return "Melee: %+.0f%% DMG" % cur_bonus
		"dexterity":
			var cur_bonus := (stats.get_ranged_damage_modifier() - 1.0) * 100.0
			return "Ranged: %+.0f%% DMG" % cur_bonus
		"intelligence":
			var cur_disc := (1.0 - stats.get_trade_discount_multiplier()) * 100.0
			return "Trade Disc: %.0f%%" % cur_disc
		_:
			return ""

func _on_upgrade_stat(stat_name: String, cost: int) -> void:
	if player_ref == null:
		return
		
	if player_ref.spend_xp(cost):
		var stats: PlayerStats = player_ref.player_stats
		stats.upgrade_stat(stat_name)
		
		# Apply derived effects immediately
		if stat_name == "vitality" and "health_component" in player_ref:
			var hc = player_ref.health_component
			var new_max: float = stats.get_max_health()
			hc.max_health = new_max
			hc.heal(PlayerStats.HEALTH_PER_VITALITY)
		elif stat_name == "endurance" and "stamina_component" in player_ref:
			var sc = player_ref.stamina_component
			var new_max: float = stats.get_max_stamina()
			sc.set_max_stamina(new_max)
			sc.restore_stamina(PlayerStats.STAMINA_PER_ENDURANCE)
			
		status_label.text = "Upgraded %s to level %d!" % [stat_name.capitalize(), stats.get_stat_value(stat_name)]
		_refresh_display()
	else:
		status_label.text = "Insufficient XP!"

func _on_rest_pressed() -> void:
	if player_ref:
		if "health_component" in player_ref and player_ref.health_component:
			player_ref.health_component.reset()
		if "stamina_component" in player_ref and player_ref.stamina_component:
			player_ref.stamina_component.reset()
		status_label.text = "Rested at the shrine. Health and stamina restored!"
