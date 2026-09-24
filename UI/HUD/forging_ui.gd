class_name ForgingUI
extends CanvasLayer

signal closed

@onready var panel: PanelContainer = $CenterContainer/PanelContainer
@onready var title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var player_xp_label: Label = $CenterContainer/PanelContainer/VBoxContainer/PlayerXPLabel

@onready var weapon_info_label: Label = $CenterContainer/PanelContainer/VBoxContainer/WeaponBox/WeaponInfoLabel
@onready var weapon_upgrade_button: Button = $CenterContainer/PanelContainer/VBoxContainer/WeaponBox/WeaponUpgradeButton

@onready var armor_info_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ArmorBox/ArmorInfoLabel
@onready var armor_upgrade_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ArmorBox/ArmorUpgradeButton

@onready var status_label: Label = $CenterContainer/PanelContainer/VBoxContainer/StatusLabel
@onready var close_button: Button = $CenterContainer/PanelContainer/VBoxContainer/CloseButton

var player_ref: Player = null

func _ready() -> void:
	visible = false
	if weapon_upgrade_button:
		weapon_upgrade_button.pressed.connect(_on_upgrade_weapon_pressed)
	if armor_upgrade_button:
		armor_upgrade_button.pressed.connect(_on_upgrade_armor_pressed)
	if close_button:
		close_button.pressed.connect(close_forging)

func open_forging(player: Player) -> void:
	player_ref = player
	visible = true
	_refresh_display()

func close_forging() -> void:
	visible = false
	closed.emit()

func _refresh_display() -> void:
	if player_ref == null:
		return
		
	player_xp_label.text = "Your Available XP: %d" % player_ref.xp
	
	# Weapon Upgrade Section
	var wpn: WeaponData = player_ref.current_weapon
	if wpn:
		var current_q := EquipmentQuality.get_quality_name(wpn.quality)
		if EquipmentQuality.can_upgrade(wpn.quality):
			var next_q := EquipmentQuality.get_quality_name(EquipmentQuality.get_next_quality(wpn.quality))
			var cost := EquipmentQuality.get_upgrade_cost(wpn.quality)
			weapon_info_label.text = "%s [%s] -> [%s]\nCost: %d XP" % [wpn.weapon_name, current_q, next_q, cost]
			weapon_upgrade_button.text = "Upgrade Weapon (%d XP)" % cost
			weapon_upgrade_button.disabled = (player_ref.xp < cost)
		else:
			weapon_info_label.text = "%s [%s] (MAX QUALITY)" % [wpn.weapon_name, current_q]
			weapon_upgrade_button.text = "Max Quality Reached"
			weapon_upgrade_button.disabled = true
	else:
		weapon_info_label.text = "No weapon equipped"
		weapon_upgrade_button.disabled = true
		
	# Armor Upgrade Section
	var arm: ArmorData = player_ref.current_armor
	if arm:
		var current_q := EquipmentQuality.get_quality_name(arm.quality)
		if EquipmentQuality.can_upgrade(arm.quality):
			var next_q := EquipmentQuality.get_quality_name(EquipmentQuality.get_next_quality(arm.quality))
			var cost := EquipmentQuality.get_upgrade_cost(arm.quality)
			armor_info_label.text = "%s [%s] -> [%s]\nCost: %d XP" % [arm.armor_name, current_q, next_q, cost]
			armor_upgrade_button.text = "Upgrade Armor (%d XP)" % cost
			armor_upgrade_button.disabled = (player_ref.xp < cost)
		else:
			armor_info_label.text = "%s [%s] (MAX QUALITY)" % [arm.armor_name, current_q]
			armor_upgrade_button.text = "Max Quality Reached"
			armor_upgrade_button.disabled = true
	else:
		armor_info_label.text = "No armor equipped"
		armor_upgrade_button.disabled = true

func _on_upgrade_weapon_pressed() -> void:
	if player_ref == null or player_ref.current_weapon == null:
		return
	var wpn := player_ref.current_weapon
	var cost := EquipmentQuality.get_upgrade_cost(wpn.quality)
	if cost > 0 and player_ref.spend_xp(cost):
		wpn.upgrade_quality()
		player_ref.equip_weapon(wpn)
		status_label.text = "Successfully upgraded %s to [%s]!" % [wpn.weapon_name, EquipmentQuality.get_quality_name(wpn.quality)]
		_refresh_display()
	else:
		status_label.text = "Insufficient XP for weapon upgrade!"

func _on_upgrade_armor_pressed() -> void:
	if player_ref == null or player_ref.current_armor == null:
		return
	var arm := player_ref.current_armor
	var cost := EquipmentQuality.get_upgrade_cost(arm.quality)
	if cost > 0 and player_ref.spend_xp(cost):
		arm.upgrade_quality()
		player_ref.equip_armor(arm)
		status_label.text = "Successfully upgraded %s to [%s]!" % [arm.armor_name, EquipmentQuality.get_quality_name(arm.quality)]
		_refresh_display()
	else:
		status_label.text = "Insufficient XP for armor upgrade!"
