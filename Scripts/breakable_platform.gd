class_name BreakablePlatform
extends StaticBody2D

enum State { IDLE, WARNING, FALLING, GONE, REAPPEARING }

@export_group("Timings & Physics")
## Duration of the shake warning before the platform falls.
@export var warning_time: float = 0.4

## Maximum pixel offset during the warning shake.
@export var shake_strength: float = 2.5

## Downward acceleration while falling.
@export var fall_gravity: float = 600.0

## Duration of the sprite fade-out during fall.
@export var fade_time: float = 0.4

## Time elapsed while broken before the platform reappears.
@export var respawn_time: float = 3.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var trigger_area: Area2D = get_node_or_null("TriggerArea")

var state: State = State.IDLE
var is_broken: bool = false
var _initial_position: Vector2 = Vector2.ZERO
var _initial_sprite_pos: Vector2 = Vector2.ZERO
var _state_timer: float = 0.0
var _fall_velocity: float = 0.0
var _active_tween: Tween = null


func _ensure_references() -> void:
	if sprite == null:
		sprite = get_node_or_null("Sprite2D")
	if collision_shape == null:
		collision_shape = get_node_or_null("CollisionShape2D")
	if trigger_area == null:
		trigger_area = get_node_or_null("TriggerArea")


func _ready() -> void:
	add_to_group("breakable_platforms")
	_ensure_references()
	_initial_position = global_position
	if sprite:
		_initial_sprite_pos = sprite.position
	
	if trigger_area and not trigger_area.body_entered.is_connected(_on_trigger_body_entered):
		trigger_area.body_entered.connect(_on_trigger_body_entered)
		trigger_area.body_exited.connect(_on_trigger_body_exited)


func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			pass
			
		State.WARNING:
			_state_timer -= delta
			if sprite:
				# Apply randomized shake offset
				sprite.position = _initial_sprite_pos + Vector2(
					randf_range(-shake_strength, shake_strength),
					randf_range(-shake_strength, shake_strength)
				)
			
			if _state_timer <= 0.0:
				_start_falling()
				
		State.FALLING:
			_state_timer -= delta
			_fall_velocity += fall_gravity * delta
			global_position.y += _fall_velocity * delta
			
			if _state_timer <= 0.0:
				_become_gone()
				
		State.GONE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_start_reappearing()
				
		State.REAPPEARING:
			# If player is currently occupying platform volume, wait until they leave
			if not _is_player_overlapping():
				_finish_reappearing()


func _on_trigger_body_entered(body: Node2D) -> void:
	if state != State.IDLE:
		return
	
	if not body.is_in_group("player"):
		return
	
	# Only trigger if player is falling onto or standing on the top surface
	if "velocity" in body and body.velocity.y < -10.0:
		return
	
	# Verify player is at or above the platform's top surface
	if body.global_position.y > global_position.y + 10.0:
		return
	
	_start_warning()


func _on_trigger_body_exited(body: Node2D) -> void:
	if state == State.REAPPEARING and body.is_in_group("player"):
		if not _is_player_overlapping():
			_finish_reappearing()


func _start_warning() -> void:
	state = State.WARNING
	_state_timer = warning_time


func _start_falling() -> void:
	state = State.FALLING
	is_broken = true
	_state_timer = fade_time
	_fall_velocity = 0.0
	
	if sprite:
		sprite.position = _initial_sprite_pos
	
	# Disable collision immediately so player falls with/through it
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	# Fade out
	_kill_tween()
	if sprite and is_inside_tree():
		_active_tween = create_tween()
		if _active_tween:
			_active_tween.tween_property(sprite, "modulate:a", 0.0, fade_time)


func _become_gone() -> void:
	state = State.GONE
	_state_timer = respawn_time
	visible = false
	if sprite:
		sprite.modulate.a = 0.0


func _start_reappearing() -> void:
	state = State.REAPPEARING
	global_position = _initial_position
	if sprite:
		sprite.position = _initial_sprite_pos
	visible = true
	
	# Fade in visual representation
	_kill_tween()
	if sprite and is_inside_tree():
		_active_tween = create_tween()
		if _active_tween:
			_active_tween.tween_property(sprite, "modulate:a", 1.0, 0.2)
	
	# If area is clear right away, finish reappearing immediately
	if not _is_player_overlapping():
		_finish_reappearing()


func _finish_reappearing() -> void:
	state = State.IDLE
	is_broken = false
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if sprite:
		sprite.modulate.a = 1.0


func _is_player_overlapping() -> bool:
	if trigger_area == null or not trigger_area.is_inside_tree():
		return false
	
	for b in trigger_area.get_overlapping_bodies():
		if b != null and is_instance_valid(b) and b.is_in_group("player"):
			return true
	return false


func _kill_tween() -> void:
	if _active_tween != null and is_instance_valid(_active_tween) and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null


## Instantly resets the platform to intact, solid, idle state.
func reset() -> void:
	_kill_tween()
	_ensure_references()
	state = State.IDLE
	is_broken = false
	_state_timer = 0.0
	_fall_velocity = 0.0
	global_position = _initial_position
	if sprite:
		sprite.position = _initial_sprite_pos
		sprite.modulate.a = 1.0
	visible = true
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
