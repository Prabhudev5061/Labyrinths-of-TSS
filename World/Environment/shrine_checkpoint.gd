class_name ShrineCheckpoint
extends Area2D

signal checkpoint_activated(checkpoint_id: String, position: Vector2)

@export var checkpoint_id: String = "shrine_baseline"
@export var shrine_name: String = "Shrine of Resilience"

var player_in_range: CharacterBody2D = null
var shrine_ui: ShrineUI = null
var is_active_checkpoint: bool = false

@onready var prompt_label: Label = $PromptLabel

var shrine_ui_scene: PackedScene = preload("res://UI/Shrine/shrine_ui.tscn")

func _ready() -> void:
	collision_layer = 32 # Layer 6: Interactable
	collision_mask = 2   # Layer 2: Player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label:
		prompt_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("interact"):
		_activate_and_open()
		get_viewport().set_input_as_handled()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.get("is_player") == true or body is CharacterBody2D:
		player_in_range = body as CharacterBody2D
		if prompt_label:
			prompt_label.text = "[E] Commune with %s" % shrine_name
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false
		if shrine_ui and shrine_ui.visible:
			shrine_ui.close_shrine()

func _activate_and_open() -> void:
	if player_in_range == null:
		return
		
	# Register active checkpoint on player
	if player_in_range.has_method("set_active_checkpoint"):
		player_in_range.set_active_checkpoint(checkpoint_id, global_position)
	elif "active_checkpoint_id" in player_in_range:
		player_in_range.active_checkpoint_id = checkpoint_id
		player_in_range.active_checkpoint_position = global_position
		
	is_active_checkpoint = true
	checkpoint_activated.emit(checkpoint_id, global_position)
	queue_redraw()
	
	if shrine_ui == null:
		shrine_ui = shrine_ui_scene.instantiate() as ShrineUI
		add_child(shrine_ui)
		shrine_ui.closed.connect(func(): if prompt_label and player_in_range: prompt_label.visible = true)
		
	shrine_ui.open_shrine(player_in_range, self)
	if prompt_label:
		prompt_label.visible = false

func _draw() -> void:
	if has_node("Sprite2D"):
		if is_active_checkpoint:
			draw_circle(Vector2(0, -28), 16.0, Color(0.2, 0.9, 0.8, 0.25))
		return
	# Shrine base stone altar
	draw_rect(Rect2(-16, -4, 32, 8), Color(0.25, 0.25, 0.3))
	# Shrine pillar / obelisk
	draw_rect(Rect2(-10, -32, 20, 28), Color(0.35, 0.35, 0.42))
	# Glowing crystal or rune flame on top
	var rune_color := Color(0.2, 0.8, 1.0, 0.9) if is_active_checkpoint else Color(0.4, 0.5, 0.6, 0.7)
	draw_circle(Vector2(0, -38), 6.0, rune_color)
	# Center rune mark
	draw_rect(Rect2(-3, -24, 6, 12), Color(0.15, 0.6, 0.9, 0.8) if is_active_checkpoint else Color(0.2, 0.2, 0.25))
