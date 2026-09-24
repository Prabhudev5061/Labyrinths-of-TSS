class_name GrappleAnchor
extends Area2D

@export var is_active: bool = true

func _ready() -> void:
	add_to_group("grapple_anchors")
	collision_layer = 32 # Layer 6: Interactable
	collision_mask = 0

func get_anchor_point() -> Vector2:
	return global_position

func _draw() -> void:
	if has_node("Sprite2D"):
		return
	if is_active:
		draw_arc(Vector2.ZERO, 9.0, 0, TAU, 24, Color(1.0, 0.85, 0.3), 3.0)
		draw_circle(Vector2.ZERO, 3.5, Color(0.9, 0.6, 0.1))

