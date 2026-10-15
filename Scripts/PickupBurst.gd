class_name PickupBurst
extends CPUParticles2D

@export_group("Particle Count & Lifetime")
## Total particle count in the confetti burst.
@export var burst_amount: int = 20:
	set(val):
		burst_amount = val
		amount = val

## Duration in seconds of the burst effect.
@export var burst_lifetime: float = 0.65:
	set(val):
		burst_lifetime = val
		lifetime = val

@export_group("Velocity & Motion")
## Minimum launch velocity.
@export var min_speed: float = 60.0:
	set(val):
		min_speed = val
		initial_velocity_min = val

## Maximum launch velocity.
@export var max_speed: float = 160.0:
	set(val):
		max_speed = val
		initial_velocity_max = val

## Downward gravity acceleration creating a light arc.
@export var gravity_force: Vector2 = Vector2(0, 140.0):
	set(val):
		gravity_force = val
		gravity = val

## Minimum rotational speed in degrees per second.
@export var min_angular_velocity: float = -360.0:
	set(val):
		min_angular_velocity = val
		angular_velocity_min = val

## Maximum rotational speed in degrees per second.
@export var max_angular_velocity: float = 360.0:
	set(val):
		max_angular_velocity = val
		angular_velocity_max = val

@export_group("Scale Range")
## Minimum pixel scale of confetti particles.
@export var min_scale: float = 2.0:
	set(val):
		min_scale = val
		scale_amount_min = val

## Maximum pixel scale of confetti particles.
@export var max_scale: float = 3.5:
	set(val):
		max_scale = val
		scale_amount_max = val

@export_group("Colors")
## Primary color (defaults to gold).
@export var primary_color: Color = Color(1.0, 0.85, 0.2, 1.0)
## Secondary color (defaults to warm white).
@export var secondary_color: Color = Color(1.0, 1.0, 0.75, 1.0)


func _ready() -> void:
	finished.connect(queue_free)


## Configures the burst position, colors, and triggers emission.
func setup(spawn_pos: Vector2, color_a: Color = primary_color, color_b: Color = secondary_color) -> void:
	global_position = spawn_pos
	
	# Build dynamic fade gradient: start at color_a, transition to color_b, fade to 0 alpha
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	grad.colors = PackedColorArray([
		color_a,
		color_b,
		Color(color_b.r, color_b.g, color_b.b, 0.0)
	])
	color_ramp = grad
	
	restart()
	emitting = true
	
	# Fallback timer in case finished signal is missed
	var cleanup_delay = maxf(0.5, burst_lifetime + 0.2)
	get_tree().create_timer(cleanup_delay).timeout.connect(func():
		if is_instance_valid(self):
			queue_free()
	)
