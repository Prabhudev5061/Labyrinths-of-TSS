extends CPUParticles2D

@export_group("Blood Tuning")
@export var base_amount: int = 35
@export var particle_lifetime: float = 0.65
@export var min_velocity: float = 80.0
@export var max_velocity: float = 260.0
@export var min_scale: float = 2.0
@export var max_scale: float = 4.5

@onready var secondary_burst: CPUParticles2D = get_node_or_null("SecondaryBurst")

func _ready() -> void:
	z_index = 50
	one_shot = true
	emitting = true
	if secondary_burst:
		secondary_burst.z_index = 50
		secondary_burst.one_shot = true
		secondary_burst.emitting = true
	if has_signal("finished"):
		finished.connect(_on_finished)

## Configures the blood burst position, direction, and scales intensity with damage.
func setup(pos: Vector2, hit_direction: Vector2 = Vector2.ZERO, damage: int = 10) -> void:
	global_position = pos
	if hit_direction != Vector2.ZERO:
		rotation = hit_direction.angle()
	
	# Scale particle count with damage (more blood for bigger hits)
	var count_multiplier = clampf(float(damage) / 15.0, 0.7, 2.0)
	amount = int(base_amount * count_multiplier)
	if secondary_burst:
		secondary_burst.amount = int(12 * count_multiplier)
		secondary_burst.restart()
		secondary_burst.emitting = true
	
	restart()
	emitting = true

func _on_finished() -> void:
	queue_free()

func _on_timer_timeout() -> void:
	queue_free()
