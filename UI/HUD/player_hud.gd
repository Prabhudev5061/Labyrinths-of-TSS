class_name PlayerHUD
extends CanvasLayer

@onready var health_bar: ProgressBar = $MarginContainer/VBoxContainer/TopRow/HealthBar
@onready var health_label: Label = $MarginContainer/VBoxContainer/TopRow/HealthBar/HealthLabel
@onready var stamina_bar: ProgressBar = $MarginContainer/VBoxContainer/TopRow/StaminaBar
@onready var stamina_label: Label = $MarginContainer/VBoxContainer/TopRow/StaminaBar/StaminaLabel
@onready var xp_label: Label = $MarginContainer/VBoxContainer/TopRow/XPLabel
@onready var weapon_label: Label = $MarginContainer/VBoxContainer/EquipmentRow/WeaponLabel
@onready var armor_label: Label = $MarginContainer/VBoxContainer/EquipmentRow/ArmorLabel
@onready var shield_label: Label = $MarginContainer/VBoxContainer/EquipmentRow/ShieldLabel
@onready var status_label: Label = $MarginContainer/VBoxContainer/StatusRow/StatusLabel
@onready var target_label: Label = $MarginContainer/VBoxContainer/StatusRow/TargetLabel
@onready var boss_modifier_label: Label = $MarginContainer/VBoxContainer/StatusRow/BossModifierLabel

var player_ref: Player = null

func setup(player: Player) -> void:
	player_ref = player
	if player_ref == null:
		return
		
	if player_ref.health_component:
		player_ref.health_component.health_changed.connect(_on_health_changed)
		_on_health_changed(player_ref.health_component.current_health, player_ref.health_component.max_health)
		
	if player_ref.stamina_component:
		player_ref.stamina_component.stamina_changed.connect(_on_stamina_changed)
		_on_stamina_changed(player_ref.stamina_component.current_stamina, player_ref.stamina_component.max_stamina)
		
	player_ref.weapon_changed.connect(_on_weapon_changed)
	player_ref.armor_changed.connect(_on_armor_changed)
	player_ref.xp_changed.connect(_on_xp_changed)
	player_ref.shield_toggled.connect(_on_shield_toggled)
	player_ref.target_changed.connect(_on_target_changed)
	player_ref.stealth_changed.connect(_on_stealth_changed)
	if player_ref.has_signal("boss_modifier_changed"):
		player_ref.boss_modifier_changed.connect(_on_boss_modifier_changed)
	
	_on_weapon_changed(player_ref.current_weapon)
	_on_armor_changed(player_ref.current_armor)
	_on_xp_changed(player_ref.xp)
	_on_shield_toggled(player_ref.has_shield_equipped)
	_on_boss_modifier_changed(player_ref.active_boss_modifier)

func _on_health_changed(current: float, maximum: float) -> void:
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label:
		health_label.text = "HP %d / %d" % [int(current), int(maximum)]

func _on_stamina_changed(current: float, maximum: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = maximum
		stamina_bar.value = current
	if stamina_label:
		stamina_label.text = "STA %d / %d" % [int(current), int(maximum)]

func _on_xp_changed(new_xp: int) -> void:
	if xp_label:
		xp_label.text = "XP: %d" % new_xp

func _on_weapon_changed(wpn: WeaponData) -> void:
	if weapon_label and wpn:
		var q_name := EquipmentQuality.get_quality_name(wpn.quality)
		weapon_label.text = "Weapon: %s [%s] (DMG: %.1f)" % [wpn.weapon_name, q_name, wpn.get_effective_damage()]

func _on_armor_changed(arm: ArmorData) -> void:
	if armor_label and arm:
		var q_name := EquipmentQuality.get_quality_name(arm.quality)
		armor_label.text = "Armor: %s [%s] (DEF: %.1f)" % [arm.armor_name, q_name, arm.get_effective_defense()]

func _on_shield_toggled(shield: bool) -> void:
	if shield_label:
		shield_label.text = "Shield: ON" if shield else "Shield: OFF (Two-Hand)"

func _on_target_changed(target: Node2D) -> void:
	if target_label:
		if target and is_instance_valid(target):
			var t_name: String = target.enemy_name if "enemy_name" in target else target.name
			target_label.text = "Target Lock: [%s]" % t_name
			target_label.visible = true
		else:
			target_label.visible = false

func _on_stealth_changed(is_stealthed: bool) -> void:
	if status_label:
		if is_stealthed:
			status_label.text = "[STEALTH / CROUCHED]"
			status_label.modulate = Color(0.4, 0.9, 1.0)
		else:
			status_label.text = ""

func _on_boss_modifier_changed(modifier: BossModifier) -> void:
	if boss_modifier_label:
		if modifier != null:
			boss_modifier_label.visible = true
			boss_modifier_label.text = "[Boss: %s]" % modifier.get_formatted_text()
			if modifier.is_buff:
				boss_modifier_label.modulate = Color(0.4, 1.0, 0.5)
			else:
				boss_modifier_label.modulate = Color(1.0, 0.45, 0.45)
		else:
			boss_modifier_label.visible = false
			boss_modifier_label.text = ""
