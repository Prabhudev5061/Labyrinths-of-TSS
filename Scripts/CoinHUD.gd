class_name CoinHUD
extends CanvasLayer

@export_group("Coin HUD Settings")
## Scale applied to the animated coin icon.
@export var icon_scale: Vector2 = Vector2(1.5, 1.5):
	set(val):
		icon_scale = val
		_apply_icon_styling()

## Spacing in pixels between the coin icon and the label.
@export var icon_spacing: int = 6:
	set(val):
		icon_spacing = val
		_apply_icon_styling()

@onready var label: Label = $MarginContainer/HBoxContainer/Label
@onready var coin_icon: AnimatedSprite2D = $MarginContainer/HBoxContainer/IconContainer/AnimatedSprite2D
@onready var icon_container: Control = $MarginContainer/HBoxContainer/IconContainer
@onready var hbox: HBoxContainer = $MarginContainer/HBoxContainer


func _ready() -> void:
	_ensure_references()
	_apply_icon_styling()
	
	if coin_icon and not coin_icon.is_playing():
		coin_icon.play("Idle")
	
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		if not gs.coin_collected.is_connected(_on_coin_collected):
			gs.coin_collected.connect(_on_coin_collected)
		_update_display(gs.get_collected(), gs.get_total())


func _ensure_references() -> void:
	if label == null:
		label = find_child("Label", true, false)
	if coin_icon == null:
		coin_icon = find_child("AnimatedSprite2D", true, false)
	if icon_container == null:
		icon_container = find_child("IconContainer", true, false)
	if hbox == null:
		hbox = find_child("HBoxContainer", true, false)


func _apply_icon_styling() -> void:
	_ensure_references()
	if coin_icon != null:
		coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		coin_icon.scale = icon_scale
	if icon_container != null and coin_icon != null:
		var base_size = Vector2(16.0, 12.0)
		var target_size = Vector2(base_size.x * icon_scale.x, base_size.y * icon_scale.y)
		icon_container.custom_minimum_size = target_size
		coin_icon.position = target_size / 2.0
	if hbox != null:
		hbox.add_theme_constant_override("separation", icon_spacing)


func _on_coin_collected(collected: int, total: int) -> void:
	_update_display(collected, total)


func _update_display(collected: int, total: int) -> void:
	_ensure_references()
	if label != null:
		label.text = "%d / %d" % [collected, total]
