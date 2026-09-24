class_name ItemPickup
extends Area2D

signal item_picked_up(item: ItemData, amount: int)

@export var item_data: ItemData = null
@export var amount: int = 1

var player_in_range: Player = null

@onready var prompt_label: Label = $PromptLabel if has_node("PromptLabel") else null
@onready var sprite: Sprite2D = $Sprite2D if has_node("Sprite2D") else null

func _ready() -> void:
	collision_layer = 32 # Layer 6: Interactable
	collision_mask = 2   # Layer 2: Player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if prompt_label:
		prompt_label.visible = false
		
	_update_visuals()

func _update_visuals() -> void:
	if item_data:
		if sprite:
			var icon_tex: Texture2D = item_data.get_icon() if item_data.has_method("get_icon") else null
			if icon_tex:
				sprite.texture = icon_tex
		if prompt_label:
			prompt_label.text = "[E] Take %s" % item_data.get_display_name()

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("interact"):
		pickup(player_in_range)
		get_viewport().set_input_as_handled()

func pickup(player: Player) -> bool:
	if player == null or item_data == null:
		return false
		
	if player.inventory:
		player.inventory.add_item(item_data, amount)
		item_picked_up.emit(item_data, amount)
		queue_free()
		return true
	return false

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		player_in_range = body
		if prompt_label:
			_update_visuals()
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false

func _draw() -> void:
	if sprite and sprite.texture:
		return
	# Draw glowing pedestal / item diamond
	draw_circle(Vector2.ZERO, 8.0, Color(0.2, 0.8, 1.0, 0.3))
	draw_polygon([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)], [Color(0.9, 0.8, 0.4)])
