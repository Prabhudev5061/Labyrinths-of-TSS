class_name VisualPlatform
extends StaticBody2D

@export var size: Vector2 = Vector2(200, 24)
@export var fill_color: Color = Color(0.18, 0.22, 0.28, 1.0)
@export var border_color: Color = Color(0.35, 0.45, 0.55, 1.0)

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y)
	draw_rect(rect, fill_color)
	draw_rect(rect, border_color, false, 2.0)
