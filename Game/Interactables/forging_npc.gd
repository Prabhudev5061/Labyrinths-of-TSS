class_name ForgingNPC
extends Area2D

@export var npc_name: String = "Master Blacksmith Thorne"

var player_in_range: Player = null
var forging_ui: ForgingUI = null

@onready var prompt_label: Label = $PromptLabel

var forging_ui_scene: PackedScene = preload("res://UI/HUD/forging_ui.tscn")

func _ready() -> void:
	collision_layer = 32 # Layer 6: Interactable
	collision_mask = 2  # Layer 2: Player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label:
		prompt_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("interact"):
		_open_forge()
		get_viewport().set_input_as_handled()

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		player_in_range = body
		if prompt_label:
			prompt_label.text = "[E] Forge Equipment"
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false
		if forging_ui:
			forging_ui.close_forging()

func _open_forge() -> void:
	if forging_ui == null:
		forging_ui = forging_ui_scene.instantiate() as ForgingUI
		add_child(forging_ui)
		forging_ui.closed.connect(func(): if prompt_label: prompt_label.visible = true)
		
	forging_ui.open_forging(player_in_range)
	if prompt_label:
		prompt_label.visible = false

func _draw() -> void:
	if has_node("Sprite2D") or has_node("AnimatedSprite2D"):
		return
	# Anvil & Blacksmith visual placeholder
	draw_rect(Rect2(-12, -24, 24, 28), Color(0.3, 0.45, 0.65)) # NPC body
	draw_rect(Rect2(14, -14, 16, 14), Color(0.2, 0.2, 0.25))   # Anvil
	draw_circle(Vector2(0, -28), 7.0, Color(0.9, 0.75, 0.6))    # Head
