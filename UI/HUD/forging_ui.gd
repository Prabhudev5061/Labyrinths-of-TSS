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
		
	if player_xp_label: player_xp_label.text = "Your Available XP: %d" % player_ref.xp
	
	# Weapon Upgrade Section
	var wpn: WeaponData = player_ref.current_weapon
	if wpn:
		var current_q := EquipmentQuality.get_quality_name(wpn.quality)
		var current_dmg := wpn.get_effective_damage()
		if EquipmentQuality.can_upgrade(wpn.quality):
			var next_q_val := EquipmentQuality.get_next_quality(wpn.quality)
			var next_q := EquipmentQuality.get_quality_name(next_q_val)
			var next_dmg := wpn.base_damage * EquipmentQuality.get_damage_multiplier(next_q_val)
			var cost := EquipmentQuality.get_upgrade_cost(wpn.quality)
			if weapon_info_label: weapon_info_label.text = "%s [%s] -> [%s]\nDamage: %.1f -> %.1f | Cost: %d XP" % [
				wpn.weapon_name, current_q, next_q, current_dmg, next_dmg, cost
			]
			if weapon_upgrade_button:
				weapon_upgrade_button.text = "Upgrade Weapon (%d XP)" % cost
				weapon_upgrade_button.disabled = (player_ref.xp < cost)
		else:
			if weapon_info_label: weapon_info_label.text = "%s [%s] (MAX QUALITY)\nDamage: %.1f (Maximum)" % [wpn.weapon_name, current_q, current_dmg]
			if weapon_upgrade_button:
				weapon_upgrade_button.text = "Max Quality Reached"
				weapon_upgrade_button.disabled = true
	else:
		if weapon_info_label: weapon_info_label.text = "No weapon equipped"
		if weapon_upgrade_button: weapon_upgrade_button.disabled = true
		
	# Armor Upgrade Section
	var arm: ArmorData = player_ref.current_armor
	if arm:
		var current_q := EquipmentQuality.get_quality_name(arm.quality)
		var current_def := arm.get_effective_defense()
		if EquipmentQuality.can_upgrade(arm.quality):
			var next_q_val := EquipmentQuality.get_next_quality(arm.quality)
			var next_q := EquipmentQuality.get_quality_name(next_q_val)
			var next_def := arm.base_defense * EquipmentQuality.get_defense_multiplier(next_q_val)
			var cost := EquipmentQuality.get_upgrade_cost(arm.quality)
			if armor_info_label: armor_info_label.text = "%s [%s] -> [%s]\nDefense: %.1f -> %.1f | Cost: %d XP" % [
				arm.armor_name, current_q, next_q, current_def, next_def, cost
			]
			if armor_upgrade_button:
				armor_upgrade_button.text = "Upgrade Armor (%d XP)" % cost
				armor_upgrade_button.disabled = (player_ref.xp < cost)
		else:
			if armor_info_label: armor_info_label.text = "%s [%s] (MAX QUALITY)\nDefense: %.1f (Maximum)" % [arm.armor_name, current_q, current_def]
			if armor_upgrade_button:
				armor_upgrade_button.text = "Max Quality Reached"
				armor_upgrade_button.disabled = true
	else:
		if armor_info_label: armor_info_label.text = "No armor equipped"
		if armor_upgrade_button: armor_upgrade_button.disabled = true

func _on_upgrade_weapon_pressed() -> void:
	if player_ref == null or player_ref.current_weapon == null:
		return
	var wpn := player_ref.current_weapon
	if not EquipmentQuality.can_upgrade(wpn.quality):
		if status_label: status_label.text = "Weapon is already at maximum quality!"
		return
	var cost := EquipmentQuality.get_upgrade_cost(wpn.quality)
	if cost > 0 and player_ref.spend_xp(cost):
		wpn.upgrade_quality()
		player_ref.equip_weapon(wpn)
		if status_label: status_label.text = "Successfully upgraded %s to [%s]!" % [wpn.weapon_name, EquipmentQuality.get_quality_name(wpn.quality)]
		_refresh_display()
	else:
		if status_label: status_label.text = "Insufficient XP for weapon upgrade! (Need %d XP)" % cost

func _on_upgrade_armor_pressed() -> void:
	if player_ref == null or player_ref.current_armor == null:
		return
	var arm := player_ref.current_armor
	if not EquipmentQuality.can_upgrade(arm.quality):
		if status_label: status_label.text = "Armor is already at maximum quality!"
		return
	var cost := EquipmentQuality.get_upgrade_cost(arm.quality)
	if cost > 0 and player_ref.spend_xp(cost):
		arm.upgrade_quality()
		player_ref.equip_armor(arm)
		if status_label: status_label.text = "Successfully upgraded %s to [%s]!" % [arm.armor_name, EquipmentQuality.get_quality_name(arm.quality)]
		_refresh_display()
	else:
		if status_label: status_label.text = "Insufficient XP for armor upgrade! (Need %d XP)" % cost
