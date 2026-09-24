class_name PortalGate
extends Area2D

signal level_completed

@export var portal_name: String = "Labyrinth Exit Portal"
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

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("interact"):
		trigger_completion()
		get_viewport().set_input_as_handled()

func trigger_completion() -> void:
	level_completed.emit()
	if prompt_label:
		prompt_label.text = "★ MECHANICS TEST LEVEL COMPLETED! ★"
		prompt_label.visible = true

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		player_in_range = body
		if prompt_label:
			prompt_label.text = "[E] Step into %s" % portal_name
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false
