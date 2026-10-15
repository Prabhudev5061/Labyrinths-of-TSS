class_name PlayerHUD
extends Control

@onready var health_bar: ProgressBar = %HealthBar
@onready var portrait_rect: TextureRect = %PortraitTexture
@onready var frame_rect: TextureRect = %FrameTexture

var _player: Node = null
var _health_tween: Tween
var _flash_tween: Tween
var _previous_health: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hook_player()
	get_tree().node_added.connect(_on_node_added)


func _hook_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]
		_connect_player(_player)
		return
	
	# Fallback search if group registration has not happened yet
	if get_tree().current_scene:
		var p = get_tree().current_scene.find_child("Player", true, false)
		if p != null:
			if p is CharacterBody2D:
				_player = p
				_connect_player(p)
			else:
				var inner = p.find_child("Player", true, false)
				if inner != null:
					_player = inner
					_connect_player(inner)


func _on_node_added(node: Node) -> void:
	if node.is_in_group("player") or node.name == "Player" and node is CharacterBody2D:
		_player = node
		_connect_player(node)


func _connect_player(p: Node) -> void:
	if p == null:
		return
	if p.has_signal("health_changed"):
		if not p.health_changed.is_connected(_on_health_changed):
			p.health_changed.connect(_on_health_changed)
	
	# Read initial health immediately to prevent race conditions on reload
	var cur = p.get("Health")
	var max_h = p.get("MaxHealth")
	if cur != null and max_h != null:
		_set_health_immediate(int(cur), int(max_h))


func _set_health_immediate(current: int, max_health: int) -> void:
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current
	_previous_health = current


func _on_health_changed(current_health: int, max_health: int) -> void:
	if health_bar == null:
		return
	
	health_bar.max_value = max_health
	
	# Smoothly animate fill
	if _health_tween and _health_tween.is_valid():
		_health_tween.kill()
	_health_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_health_tween.tween_property(health_bar, "value", float(current_health), 0.2)
	
	# Flash effect
	if _previous_health != -1:
		if current_health < _previous_health:
			_flash_damage()
		elif current_health > _previous_health:
			_flash_heal()
	
	_previous_health = current_health


func _flash_damage() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	health_bar.modulate = Color(1.5, 1.2, 1.2, 1.0) # Bright flash
	_flash_tween = create_tween()
	_flash_tween.tween_property(health_bar, "modulate", Color(1, 1, 1, 1), 0.18)


func _flash_heal() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	health_bar.modulate = Color(0.6, 1.4, 0.6, 1.0) # Green flash
	_flash_tween = create_tween()
	_flash_tween.tween_property(health_bar, "modulate", Color(1, 1, 1, 1), 0.22)
