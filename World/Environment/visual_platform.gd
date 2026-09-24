@tool
class_name VisualPlatform
extends StaticBody2D

@export var size: Vector2 = Vector2(200, 24):
	set(v):
		size = v
		queue_redraw()

@export var fill_color: Color = Color(0.18, 0.22, 0.28, 1.0)
@export var border_color: Color = Color(0.35, 0.45, 0.55, 1.0)
@export var use_stone_texture: bool = true

var _tex_brick: Texture2D = null

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_load_textures()
	queue_redraw()

func _load_textures() -> void:
	if ResourceLoader.exists("res://Assets/Environment/Tiles/legacy_stone_brick.png"):
		_tex_brick = load("res://Assets/Environment/Tiles/legacy_stone_brick.png")

func _draw() -> void:
	if _tex_brick == null and use_stone_texture:
		_load_textures()

	var rect := Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y)
	
	if not use_stone_texture or _tex_brick == null:
		draw_rect(rect, fill_color)
		draw_rect(rect, border_color, false, 2.0)
		return

	# Tiled ashlar stone brick masonry
	draw_texture_rect(_tex_brick, rect, true)

	# Carved stone top ledge highlight & beveled edge
	draw_line(Vector2(rect.position.x, rect.position.y + 0.5), Vector2(rect.end.x, rect.position.y + 0.5), Color(0.65, 0.70, 0.80, 0.85), 1.0)
	draw_line(Vector2(rect.position.x, rect.position.y + 1.5), Vector2(rect.end.x, rect.position.y + 1.5), Color(0.40, 0.44, 0.52, 0.55), 1.0)

	# Deep vertical side borders
	draw_line(Vector2(rect.position.x + 0.5, rect.position.y), Vector2(rect.position.x + 0.5, rect.end.y), Color(0.10, 0.10, 0.14, 0.9), 1.0)
	draw_line(Vector2(rect.end.x - 0.5, rect.position.y), Vector2(rect.end.x - 0.5, rect.end.y), Color(0.10, 0.10, 0.14, 0.9), 1.0)

	# Bottom shadow for strong grounding and depth
	draw_rect(Rect2(rect.position.x, rect.end.y - 2.0, rect.size.x, 2.0), Color(0.04, 0.04, 0.06, 0.9))
