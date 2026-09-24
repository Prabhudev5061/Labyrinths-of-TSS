class_name NPCBase
extends Area2D

signal interaction_opened(player: Player)
signal interaction_closed

@export var npc_name: String = "NPC"
@export var prompt_message: String = "Talk"

var player_in_range: Player = null
var is_interface_open: bool = false

@onready var prompt_label: Label = get_node_or_null("PromptLabel")

func _ready() -> void:
	collision_layer = 32 # Layer 6: Interactable
	collision_mask = 2   # Layer 2: Player
	body_entered.connect(_on_npc_body_entered)
	body_exited.connect(_on_npc_body_exited)
	if prompt_label:
		prompt_label.visible = false
	_setup_npc()

func _setup_npc() -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and not is_interface_open and event.is_action_pressed("interact"):
		interact(player_in_range)
		get_viewport().set_input_as_handled()

func interact(player: Player) -> void:
	if player == null:
		return
	is_interface_open = true
	if prompt_label:
		prompt_label.visible = false
	interaction_opened.emit(player)
	_on_interact(player)

func _on_interact(_player: Player) -> void:
	pass

func close_interface() -> void:
	is_interface_open = false
	if player_in_range and prompt_label:
		prompt_label.visible = true
	interaction_closed.emit()

func _on_npc_body_entered(body: Node2D) -> void:
	if body is Player:
		player_in_range = body
		if prompt_label and not is_interface_open:
			prompt_label.text = "[E] %s" % prompt_message
			prompt_label.visible = true

func _on_npc_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false
		if is_interface_open:
			close_interface()
