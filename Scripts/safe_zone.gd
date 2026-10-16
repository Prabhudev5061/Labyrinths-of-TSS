class_name SafeZone
extends Area2D

@export var radius: float = 60.0:
	set(value):
		radius = value
		queue_redraw()

@export var aura_color: Color = Color(0.2, 0.8, 0.5, 0.18)
@export var border_color: Color = Color(0.3, 0.9, 0.6, 0.45)

func _ready() -> void:
	add_to_group("safe_zone")
	collision_layer = 0
	collision_mask = 1 | 2
	var col = find_child("CollisionShape2D", false, false) as CollisionShape2D
	if col and col.shape is CircleShape2D:
		(col.shape as CircleShape2D).radius = radius
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, aura_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, border_color, 1.5)
