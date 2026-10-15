class_name HealOrb
extends Node2D

@export_group("Homing Physics")
## Duration of the initial outward scatter phase before homing starts.
@export var scatter_duration: float = 0.2
## Initial speed during the scatter phase.
@export var scatter_speed: float = 130.0
## Maximum homing speed toward the player.
@export var max_speed: float = 360.0
## Homing acceleration toward the player.
@export var acceleration: float = 900.0

@export_group("Visuals")
## Radius of the drawn blood orb.
@export var orb_radius: float = 3.5
## Outer blood red color.
@export var orb_color: Color = Color(0.92, 0.12, 0.15, 0.95)
## Inner bright glow core.
@export var orb_core_color: Color = Color(1.0, 0.65, 0.65, 1.0)
## Tint of the player blink when the orb is absorbed.
@export var heal_blink_color: Color = Color(0.4, 1.0, 0.6, 1.0)

@export_group("Healing")
## Health restored to the player by this orb.
@export var heal_amount: int = 2

var target: Node2D = null
var velocity: Vector2 = Vector2.ZERO
var state: int = 0 # 0: SCATTER, 1: HOMING
var scatter_timer: float = 0.0
var _pulse_time: float = 0.0


func _ready() -> void:
	add_to_group("heal_orbs")
	z_index = 65


func setup(start_pos: Vector2, homing_target: Node2D, heal_val: int = 2, custom_scatter_dir: Vector2 = Vector2.ZERO) -> void:
	global_position = start_pos
	target = homing_target
	heal_amount = heal_val
	
	var angle: float = randf_range(0.0, TAU)
	if custom_scatter_dir != Vector2.ZERO:
		angle = custom_scatter_dir.angle() + randf_range(-0.4, 0.4)
	var dir = Vector2.from_angle(angle)
	velocity = dir * randf_range(scatter_speed * 0.75, scatter_speed * 1.25)
	state = 0
	scatter_timer = scatter_duration


func _draw() -> void:
	draw_circle(Vector2.ZERO, orb_radius, orb_color)
	draw_circle(Vector2.ZERO, orb_radius * 0.5, orb_core_color)


var _is_absorbed: bool = false


func _process(delta: float) -> void:
	if _is_absorbed:
		return
	
	# Cancel and clean up if target is freed or dead
	if target == null or not is_instance_valid(target) or target.get("IsDead") == true:
		queue_free()
		return
	
	_pulse_time += delta * 14.0
	var scale_pulse = 1.0 + sin(_pulse_time) * 0.15
	scale = Vector2(scale_pulse, scale_pulse)
	
	# Target torso (offset slightly above player origin)
	var target_pos = target.global_position + Vector2(0, -10)
	
	if state == 0:
		scatter_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, scatter_speed * 2.2 * delta)
		global_position += velocity * delta
		if scatter_timer <= 0.0:
			state = 1
	else:
		var to_target = target_pos - global_position
		var dist = to_target.length()
		
		# Arrival / absorption
		if dist < 14.0:
			_absorb()
			return
		
		var desired_dir = to_target.normalized()
		var target_vel = desired_dir * max_speed
		velocity = velocity.move_toward(target_vel, acceleration * delta)
		global_position += velocity * delta


func _absorb() -> void:
	if _is_absorbed:
		return
	_is_absorbed = true
	set_process(false)
	hide()
	
	if target != null and is_instance_valid(target) and target.get("IsDead") != true:
		if target.has_method("heal"):
			target.heal(heal_amount)
		
		var spr = target.get("Sprite") as CanvasItem
		if spr != null and is_instance_valid(spr):
			CombatEffects.blink_sprite(spr, 0.2, heal_blink_color)
	
	queue_free()
