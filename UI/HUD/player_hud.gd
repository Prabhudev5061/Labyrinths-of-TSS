class_name PlayerHUD
extends CanvasLayer

@onready var health_bar: ProgressBar = $TopLeftBars/HBoxContainer/BarsVBox/HealthContainer/HealthBar
@onready var health_damage_bar: ProgressBar = $TopLeftBars/HBoxContainer/BarsVBox/HealthContainer/HealthDamageBar
@onready var health_label: Label = $TopLeftBars/HBoxContainer/BarsVBox/HealthContainer/HealthBar/HealthLabel
@onready var stamina_bar: ProgressBar = $TopLeftBars/HBoxContainer/BarsVBox/StaminaContainer/StaminaBar
@onready var stamina_label: Label = $TopLeftBars/HBoxContainer/BarsVBox/StaminaContainer/StaminaBar/StaminaLabel

@onready var xp_label: Label = $TopRightXP/XPContainer/HBoxContainer/XPLabel

@onready var weapon_icon: TextureRect = $BottomLeftEquipment/HBoxContainer/WeaponDiamond/WeaponIcon
@onready var quality_badge: Label = $BottomLeftEquipment/HBoxContainer/WeaponDiamond/QualityBadge
@onready var shield_slot: TextureRect = $BottomLeftEquipment/HBoxContainer/ShieldSlot
@onready var shield_label: Label = $BottomLeftEquipment/HBoxContainer/ShieldSlot/ShieldLabel
@onready var flask_count_label: Label = $BottomLeftEquipment/HBoxContainer/ItemCircle/FlaskCountLabel

@onready var weapon_label: Label = $BottomLeftEquipment/HBoxContainer/StatMiniBadge/VBoxContainer/WeaponLabel
@onready var armor_label: Label = $BottomLeftEquipment/HBoxContainer/StatMiniBadge/VBoxContainer/ArmorLabel

@onready var boss_modifier_label: Label = $CenterAlerts/VBoxContainer/BossModifierLabel
@onready var target_label: Label = $CenterAlerts/VBoxContainer/TargetLabel
@onready var status_label: Label = $CenterAlerts/VBoxContainer/StatusLabel

var player_ref: Player = null
var _damage_tween: Tween = null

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
		
	if player_ref.inventory:
		player_ref.inventory.inventory_updated.connect(_update_flask_count)
	
	_on_weapon_changed(player_ref.current_weapon)
	_on_armor_changed(player_ref.current_armor)
	_on_xp_changed(player_ref.xp)
	_on_shield_toggled(player_ref.has_shield_equipped)
	_on_boss_modifier_changed(player_ref.active_boss_modifier)
	_update_flask_count()

func _on_health_changed(current: float, maximum: float) -> void:
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label:
		health_label.text = "%d / %d" % [int(current), int(maximum)]
	if health_damage_bar:
		health_damage_bar.max_value = maximum
		if _damage_tween and _damage_tween.is_valid():
			_damage_tween.kill()
		_damage_tween = create_tween()
		_damage_tween.tween_interval(0.35)
		_damage_tween.tween_property(health_damage_bar, "value", current, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_stamina_changed(current: float, maximum: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = maximum
		stamina_bar.value = current
	if stamina_label:
		stamina_label.text = "%d / %d" % [int(current), int(maximum)]

func _on_xp_changed(new_xp: int) -> void:
	if xp_label:
		xp_label.text = "%d XP" % new_xp

func _on_weapon_changed(wpn: WeaponData) -> void:
	if wpn == null:
		if weapon_label:
			weapon_label.text = "Unarmed"
		if weapon_icon:
			weapon_icon.texture = null
		if quality_badge:
			quality_badge.text = ""
		return

	var q_name := EquipmentQuality.get_quality_name(wpn.quality)
	var q_color := Color(0.7, 0.7, 0.7)
	if wpn.quality == EquipmentQuality.Quality.GOOD:
		q_color = Color(0.35, 0.8, 1.0)
	elif wpn.quality == EquipmentQuality.Quality.BEST:
		q_color = Color(1.0, 0.85, 0.3)
		
	if quality_badge:
		quality_badge.text = "[%s]" % q_name
		quality_badge.modulate = q_color
		
	if weapon_icon and wpn.has_method("get_visual_texture"):
		var tex := wpn.get_visual_texture()
		weapon_icon.texture = tex
		
	if weapon_label:
		weapon_label.text = "%s [%s] (DMG: %.1f)" % [wpn.weapon_name, q_name, wpn.get_effective_damage()]
		weapon_label.modulate = q_color

func _on_armor_changed(arm: ArmorData) -> void:
	if armor_label:
		if arm:
			var q_name := EquipmentQuality.get_quality_name(arm.quality)
			armor_label.text = "%s [%s] (DEF: %.1f)" % [arm.armor_name, q_name, arm.get_effective_defense()]
		else:
			armor_label.text = "No Armor (DEF: 0.0)"

func _on_shield_toggled(shield: bool) -> void:
	if shield_slot:
		shield_slot.modulate = Color(1.0, 1.0, 1.0, 1.0) if shield else Color(0.5, 0.5, 0.5, 0.5)
	if shield_label:
		shield_label.text = "SHIELD" if shield else "2-HAND"
		shield_label.modulate = Color(0.4, 0.9, 1.0) if shield else Color(0.8, 0.6, 0.4)

func _update_flask_count() -> void:
	if flask_count_label and player_ref and player_ref.inventory:
		var count: int = player_ref.inventory.get_item_count("healing_flask")
		flask_count_label.text = "x%d" % count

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
			status_label.text = "[ STEALTH / CROUCHED ]"
			status_label.visible = true
		else:
			status_label.visible = false

func _on_boss_modifier_changed(modifier: BossModifier) -> void:
	if boss_modifier_label:
		if modifier != null:
			boss_modifier_label.visible = true
			boss_modifier_label.text = "[Trial Blessing: %s]" % modifier.get_formatted_text()
			if modifier.is_buff:
				boss_modifier_label.modulate = Color(0.4, 1.0, 0.5)
			else:
				boss_modifier_label.modulate = Color(1.0, 0.45, 0.45)
		else:
			boss_modifier_label.visible = false
			boss_modifier_label.text = ""
