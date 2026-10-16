class_name PlayerHUD
extends Control

enum PortraitMode { HEAD, HEART }

@export var ui_animations_enabled: bool = true

@export_group("Portrait Settings")
@export var portrait_mode: PortraitMode = PortraitMode.HEAD:
	set(val):
		portrait_mode = val
		_apply_portrait_mode()

@export var heartbeat_strength: float = 1.15
@export var heartbeat_speed: float = 1.0

@export_group("Coin Settings")
@export var show_total: bool = true:
	set(val):
		show_total = val
		_refresh_coin_display()

@export var icon_scale: Vector2 = Vector2(1.0, 1.0):
	set(val):
		icon_scale = val
		if coin_icon:
			coin_icon.scale = val

@onready var health_bar: ProgressBar = %HealthBar
@onready var ghost_bar: ProgressBar = %GhostBar
@onready var portrait_rect: TextureRect = %PortraitTexture
@onready var frame_rect: TextureRect = %FrameTexture
@onready var coin_icon: AnimatedSprite2D = %CoinIcon
@onready var coin_label: Label = %CoinLabel
@onready var coin_icon_container: Control = %CoinIconContainer

var _player: Node = null
var _health_tween: Tween
var _ghost_tween: Tween
var _flash_tween: Tween
var _portrait_tween: Tween
var _heartbeat_tween: Tween
var _pulse_tween: Tween
var _previous_health: int = -1

var _current_coins: int = 0
var _total_coins: int = 0

var _head_atlas: AtlasTexture
var _heart_texture: Texture2D
const HEAD_SPRITE = preload("res://Assets/Player/Colour1/_Idle.png")


func _init() -> void:
	_head_atlas = AtlasTexture.new()
	_head_atlas.atlas = HEAD_SPRITE
	_head_atlas.region = Rect2(46, 42, 16, 16)
	_head_atlas.filter_clip = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_portrait_mode()
	_setup_coins()
	_hook_player()
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if _heartbeat_tween and _heartbeat_tween.is_valid():
		_heartbeat_tween.kill()
	if _portrait_tween and _portrait_tween.is_valid():
		_portrait_tween.kill()
	if _health_tween and _health_tween.is_valid():
		_health_tween.kill()
	if _ghost_tween and _ghost_tween.is_valid():
		_ghost_tween.kill()
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	
	if _player != null and is_instance_valid(_player):
		if _player.has_signal("health_changed") and _player.health_changed.is_connected(_on_health_changed):
			_player.health_changed.disconnect(_on_health_changed)
	
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		if gs.coin_collected.is_connected(_on_coin_collected):
			gs.coin_collected.disconnect(_on_coin_collected)
		if gs.has_signal("secret_found") and gs.secret_found.is_connected(_on_secret_found):
			gs.secret_found.disconnect(_on_secret_found)


func _get_heart_texture() -> Texture2D:
	if _heart_texture != null:
		return _heart_texture
	var path = "res://Assets/UI/heart_icon.png"
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			_heart_texture = res
			return _heart_texture
	var img = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and not img.is_empty():
		_heart_texture = ImageTexture.create_from_image(img)
		return _heart_texture
	return null


func _apply_portrait_mode() -> void:
	if portrait_rect == null:
		return
	
	if _heartbeat_tween and _heartbeat_tween.is_valid():
		_heartbeat_tween.kill()
	
	portrait_rect.pivot_offset = Vector2(8, 8)
	portrait_rect.position = Vector2(6, 6)
	portrait_rect.scale = Vector2.ONE
	
	if portrait_mode == PortraitMode.HEAD:
		portrait_rect.texture = _head_atlas
	elif portrait_mode == PortraitMode.HEART:
		portrait_rect.texture = _get_heart_texture()
		if ui_animations_enabled:
			_start_heartbeat()


func _start_heartbeat() -> void:
	if _heartbeat_tween and _heartbeat_tween.is_valid():
		_heartbeat_tween.kill()
	_heartbeat_tween = create_tween().set_loops()
	var base_dur = 0.8 / max(heartbeat_speed, 0.1)
	_heartbeat_tween.tween_property(portrait_rect, "scale", Vector2.ONE * heartbeat_strength, base_dur * 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_heartbeat_tween.tween_property(portrait_rect, "scale", Vector2.ONE, base_dur * 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var secondary_strength = 1.0 + (heartbeat_strength - 1.0) * 0.5
	_heartbeat_tween.tween_property(portrait_rect, "scale", Vector2.ONE * secondary_strength, base_dur * 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_heartbeat_tween.tween_property(portrait_rect, "scale", Vector2.ONE, base_dur * 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_heartbeat_tween.tween_interval(base_dur * 0.45)


func _setup_coins() -> void:
	if coin_icon and not coin_icon.is_playing():
		coin_icon.play("Idle")
	
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		if not gs.coin_collected.is_connected(_on_coin_collected):
			gs.coin_collected.connect(_on_coin_collected)
		if gs.has_signal("secret_found") and not gs.secret_found.is_connected(_on_secret_found):
			gs.secret_found.connect(_on_secret_found)
		
		var cur_total = gs.get_total()
		if cur_total == 0:
			var coins = get_tree().get_nodes_in_group("coin")
			if coins.size() > 0:
				cur_total = coins.size()
		_update_coins(gs.get_collected(), cur_total)


func _on_coin_collected(collected: int, total: int) -> void:
	if ui_animations_enabled and collected > _current_coins:
		_pop_coin_icon()
	_update_coins(collected, total)


func _pop_coin_icon() -> void:
	if coin_icon_container:
		coin_icon_container.pivot_offset = coin_icon_container.size / 2.0
		var t = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(coin_icon_container, "scale", Vector2(1.35, 1.35), 0.1)
		t.tween_property(coin_icon_container, "scale", Vector2.ONE, 0.15)


func _on_secret_found(_buff_type: int) -> void:
	_flash_heal()
	_spawn_heal_sparkle()


func _update_coins(collected: int, total: int) -> void:
	_current_coins = collected
	_total_coins = total
	_refresh_coin_display()


func _refresh_coin_display() -> void:
	if coin_label == null:
		return
	if show_total:
		coin_label.text = "%d / %d" % [_current_coins, _total_coins]
	else:
		coin_label.text = "%d" % _current_coins


func _hook_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]
		_connect_player(_player)
		return
	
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
	if node.is_in_group("player") or (node.name == "Player" and node is CharacterBody2D):
		_player = node
		_connect_player(node)


func _connect_player(p: Node) -> void:
	if p == null:
		return
	if p.has_signal("health_changed"):
		if not p.health_changed.is_connected(_on_health_changed):
			p.health_changed.connect(_on_health_changed)
	
	var cur = p.get("Health")
	var max_h = p.get("MaxHealth")
	if cur != null and max_h != null:
		_set_health_immediate(int(cur), int(max_h))


func _set_health_immediate(current: int, max_health: int) -> void:
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current
	if ghost_bar:
		ghost_bar.max_value = max_health
		ghost_bar.value = current
	_previous_health = current
	_check_low_health_pulse(current, max_health)


func _on_health_changed(current_health: int, max_health: int) -> void:
	if health_bar == null:
		return
	
	health_bar.max_value = max_health
	if ghost_bar:
		ghost_bar.max_value = max_health
	
	if ui_animations_enabled:
		if _health_tween and _health_tween.is_valid():
			_health_tween.kill()
		_health_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_health_tween.tween_property(health_bar, "value", float(current_health), 0.15)
		
		if _previous_health != -1:
			if current_health < _previous_health:
				# Damage: ghost bar trails behind and then catches up
				if _ghost_tween and _ghost_tween.is_valid():
					_ghost_tween.kill()
				_ghost_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_ghost_tween.tween_interval(0.25)
				_ghost_tween.tween_property(ghost_bar, "value", float(current_health), 0.35)
				_flash_damage()
			elif current_health > _previous_health:
				# Heal: ghost bar immediately matches, green sparkle
				if ghost_bar:
					ghost_bar.value = current_health
				_flash_heal()
				_spawn_heal_sparkle()
	else:
		health_bar.value = current_health
		if ghost_bar:
			ghost_bar.value = current_health
	
	_check_low_health_pulse(current_health, max_health)
	_previous_health = current_health


func _check_low_health_pulse(current: int, max_h: int) -> void:
	var is_low = (max_h > 0 and float(current) / float(max_h) <= 0.25 and current > 0)
	if is_low and ui_animations_enabled:
		if _pulse_tween == null or not _pulse_tween.is_valid():
			_pulse_tween = create_tween().set_loops()
			_pulse_tween.tween_property(health_bar, "modulate", Color(1.35, 0.45, 0.45, 1.0), 0.55).set_trans(Tween.TRANS_SINE)
			_pulse_tween.tween_property(health_bar, "modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE)
	else:
		if _pulse_tween and _pulse_tween.is_valid():
			_pulse_tween.kill()
			if health_bar:
				health_bar.modulate = Color.WHITE


func _flash_damage() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	health_bar.modulate = Color(1.5, 1.2, 1.2, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(health_bar, "modulate", Color.WHITE, 0.18)
	
	if portrait_rect != null:
		if _portrait_tween and _portrait_tween.is_valid():
			_portrait_tween.kill()
		_portrait_tween = create_tween()
		portrait_rect.modulate = Color(2.0, 0.6, 0.6, 1.0)
		_portrait_tween.tween_property(portrait_rect, "modulate", Color.WHITE, 0.2)
		_portrait_tween.parallel().tween_property(portrait_rect, "position", Vector2(8, 6), 0.05)
		_portrait_tween.tween_property(portrait_rect, "position", Vector2(4, 6), 0.05)
		_portrait_tween.tween_property(portrait_rect, "position", Vector2(6, 6), 0.05)


func _flash_heal() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	health_bar.modulate = Color(0.6, 1.4, 0.6, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(health_bar, "modulate", Color.WHITE, 0.22)
	
	if portrait_rect != null:
		if _portrait_tween and _portrait_tween.is_valid():
			_portrait_tween.kill()
		_portrait_tween = create_tween()
		portrait_rect.modulate = Color(0.6, 2.0, 0.6, 1.0)
		_portrait_tween.tween_property(portrait_rect, "modulate", Color.WHITE, 0.25)


func _spawn_heal_sparkle() -> void:
	var ce = get_node_or_null("/root/CombatEffects")
	if ce and health_bar:
		var spawn_pos = health_bar.global_position + Vector2(health_bar.size.x * (float(health_bar.value) / float(max(health_bar.max_value, 1.0))), health_bar.size.y / 2.0)
		ce.spawn_pickup_burst(self, spawn_pos, Color(0.35, 1.0, 0.45, 1.0), Color(0.85, 1.0, 0.85, 1.0))


var _is_bleeding: bool = false
var _in_grace: bool = false

## Updates the health bar appearance based on active bleed drain or grace period.
func set_bleed_status(is_bleeding: bool, in_grace: bool) -> void:
	if _is_bleeding == is_bleeding and _in_grace == in_grace:
		return
	_is_bleeding = is_bleeding
	_in_grace = in_grace
	
	if not health_bar:
		return
	
	if _flash_tween != null and _flash_tween.is_valid():
		return
	
	if _is_bleeding:
		health_bar.modulate = Color(1.15, 0.75, 0.75, 1.0)
	elif _in_grace:
		health_bar.modulate = Color(0.88, 0.88, 0.95, 1.0)
	else:
		health_bar.modulate = Color.WHITE
