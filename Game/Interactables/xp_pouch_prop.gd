class_name XPPouchProp
extends Area2D

signal collected(player: Player, xp_amount: int)

@export var pouch_data: XPPouchData
@export var prop_id: String = ""
@export var is_collected: bool = false

var player_in_range: Player = null

@onready var prompt_label: Label = get_node_or_null("PromptLabel")
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D")

func _ready() -> void:
	collision_layer = 32 # Layer 6: Interactable
	collision_mask = 2   # Layer 2: Player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if pouch_data == null:
		var default_res := load("res://Data/Items/faint_xp_pouch.tres") as XPPouchData
		if default_res:
			pouch_data = default_res
			
	if is_collected:
		_set_collected_state()
	else:
		if prompt_label:
			prompt_label.visible = false
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if is_collected or player_in_range == null:
		return
		
	if event.is_action_pressed("interact"):
		collect(player_in_range)
		get_viewport().set_input_as_handled()

func collect(player: Player) -> bool:
	if is_collected or player == null:
		return false
		
	is_collected = true
	var xp_to_award: int = pouch_data.xp_value if pouch_data else 50
	player.add_xp(xp_to_award)
	collected.emit(player, xp_to_award)
	_set_collected_state()
	queue_redraw()
	return true

func _set_collected_state() -> void:
	if prompt_label:
		prompt_label.visible = false
	# We can keep monitoring or disable it
	set_deferred("monitoring", false)

func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	if body is Player:
		player_in_range = body
		if prompt_label:
			var pouch_name := pouch_data.item_name if pouch_data else "Adventurer's Remains"
			prompt_label.text = "[E] Inspect %s" % pouch_name
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false

func _draw() -> void:
	if is_collected:
		# Dim scattered bones / looted remains
		draw_line(Vector2(-8, 6), Vector2(8, 6), Color(0.3, 0.3, 0.3), 2.0)
		draw_circle(Vector2(-2, 4), 3.0, Color(0.35, 0.35, 0.35))
		draw_circle(Vector2(4, 5), 2.0, Color(0.3, 0.3, 0.3))
		return
		
	var aura_color: Color = pouch_data.tier_color if pouch_data else Color(0.8, 0.8, 0.8)
	var glow := aura_color
	glow.a = 0.25
	
	# Glowing aura
	draw_circle(Vector2(0, 0), 14.0, glow)
	
	if pouch_data and pouch_data.has_method("get_icon"):
		var icon_tex: Texture2D = pouch_data.get_icon()
		if icon_tex:
			draw_texture(icon_tex, Vector2(-16, -16))
			return
	
	# Fallback remains skull & pouch base
	draw_circle(Vector2(-3, 2), 4.0, Color(0.85, 0.82, 0.75)) # Skull
	draw_circle(Vector2(-4, 1), 1.0, Color(0.15, 0.15, 0.15)) # Eye socket
	draw_circle(Vector2(-2, 1), 1.0, Color(0.15, 0.15, 0.15)) # Eye socket
	
	# XP Pouch bag
	draw_rect(Rect2(1, -2, 7, 8), Color(0.45, 0.3, 0.15)) # Leather pouch
	draw_line(Vector2(1, -2), Vector2(8, -2), aura_color, 1.5) # Glowing tie
	draw_circle(Vector2(4, 2), 2.0, aura_color) # Glowing rune
