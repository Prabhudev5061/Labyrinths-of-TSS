@tool
class_name VisualPlatform
extends StaticBody2D

@export var size: Vector2 = Vector2(200, 24):
	set(v):
		size = v
		queue_redraw()

@export var fill_color: Color = Color(0.12, 0.14, 0.18, 1.0)
@export var border_color: Color = Color(0.28, 0.34, 0.42, 1.0)
@export var use_stone_texture: bool = true

var _tex_plat_left: Texture2D = null
var _tex_plat_mid: Texture2D = null
var _tex_plat_right: Texture2D = null
var _tex_stone_fill: Texture2D = null
var _tex_wall_left: Texture2D = null
var _tex_wall_right: Texture2D = null

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_load_textures()
	queue_redraw()

func _load_textures() -> void:
	if ResourceLoader.exists("res://Assets/Environment/Tiles/cave_plat_left.png"):
		_tex_plat_left = load("res://Assets/Environment/Tiles/cave_plat_left.png")
	if ResourceLoader.exists("res://Assets/Environment/Tiles/cave_plat_mid.png"):
		_tex_plat_mid = load("res://Assets/Environment/Tiles/cave_plat_mid.png")
	if ResourceLoader.exists("res://Assets/Environment/Tiles/cave_plat_right.png"):
		_tex_plat_right = load("res://Assets/Environment/Tiles/cave_plat_right.png")
	if ResourceLoader.exists("res://Assets/Environment/Tiles/cave_stone_fill.png"):
		_tex_stone_fill = load("res://Assets/Environment/Tiles/cave_stone_fill.png")
	if ResourceLoader.exists("res://Assets/Environment/Tiles/cave_wall_left.png"):
		_tex_wall_left = load("res://Assets/Environment/Tiles/cave_wall_left.png")
	if ResourceLoader.exists("res://Assets/Environment/Tiles/cave_wall_right.png"):
		_tex_wall_right = load("res://Assets/Environment/Tiles/cave_wall_right.png")

func _draw() -> void:
	if (_tex_plat_mid == null or _tex_stone_fill == null) and use_stone_texture:
		_load_textures()

	var rect := Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y)
	
	if not use_stone_texture or _tex_plat_mid == null or _tex_stone_fill == null:
		draw_rect(rect, fill_color)
		draw_rect(rect, border_color, false, 2.0)
		return

	# Case 1: Thin Floating Ledges / Steps (size.y <= 32)
	if size.y <= 32:
		_draw_thin_platform(rect)
		return

	# Case 2: Deep Ground / Bedrock Foundations / Walls (size.y > 32)
	_draw_deep_ground(rect)

func _draw_thin_platform(rect: Rect2) -> void:
	# Subtle dark backing under the thin ledge
	draw_rect(rect, Color(0.08, 0.09, 0.12, 0.95))
	
	var left_w: float = minf(32.0, rect.size.x * 0.35)
	var right_w: float = minf(32.0, rect.size.x * 0.35)
	var mid_w: float = maxf(0.0, rect.size.x - left_w - right_w)

	# Left ledge cap
	if _tex_plat_left:
		var src_l := Rect2(48.0 - left_w, 0.0, left_w, minf(rect.size.y, 32.0))
		draw_texture_rect_region(_tex_plat_left, Rect2(rect.position.x, rect.position.y, left_w, rect.size.y), src_l)
	
	# Middle repeating surface
	if _tex_plat_mid and mid_w > 0.0:
		var src_m := Rect2(0.0, 0.0, 16.0, minf(rect.size.y, 16.0))
		draw_texture_rect_region(_tex_plat_mid, Rect2(rect.position.x + left_w, rect.position.y, mid_w, rect.size.y), src_m)
	
	# Right ledge cap
	if _tex_plat_right:
		var src_r := Rect2(0.0, 0.0, right_w, minf(rect.size.y, 32.0))
		draw_texture_rect_region(_tex_plat_right, Rect2(rect.end.x - right_w, rect.position.y, right_w, rect.size.y), src_r)

	# Top crisp rock rim highlight
	draw_line(Vector2(rect.position.x, rect.position.y + 0.5), Vector2(rect.end.x, rect.position.y + 0.5), Color(0.60, 0.66, 0.76, 0.75), 1.0)
	# Bottom shadow for grounding
	draw_line(Vector2(rect.position.x, rect.end.y - 0.5), Vector2(rect.end.x, rect.end.y - 0.5), Color(0.04, 0.04, 0.06, 0.9), 1.0)

func _draw_deep_ground(rect: Rect2) -> void:
	# 1. Solid deep bedrock interior fill (from y+16 to bottom)
	var fill_rect := Rect2(rect.position.x, rect.position.y + 16.0, rect.size.x, rect.size.y - 16.0)
	draw_texture_rect(_tex_stone_fill, fill_rect, true)

	# 2. Side wall borders (optional decorative bedrock edges)
	var wall_h: float = rect.size.y - 32.0
	if wall_h > 0.0 and rect.size.x >= 48.0:
		if _tex_wall_left:
			draw_texture_rect(_tex_wall_left, Rect2(rect.position.x, rect.position.y + 32.0, 16.0, wall_h), true)
		if _tex_wall_right:
			draw_texture_rect(_tex_wall_right, Rect2(rect.end.x - 16.0, rect.position.y + 32.0, 16.0, wall_h), true)

	# 3. Top authentic cavern walking surface
	if rect.size.x >= 80.0:
		# Left carved corner with stalactite overhang
		if _tex_plat_left:
			draw_texture_rect(_tex_plat_left, Rect2(rect.position.x, rect.position.y, 48.0, 32.0), false)
		
		# Right carved corner
		if _tex_plat_right:
			draw_texture_rect(_tex_plat_right, Rect2(rect.end.x - 32.0, rect.position.y, 32.0, 32.0), false)
		
		# Middle repeating carved ledge
		var mid_w: float = rect.size.x - 48.0 - 32.0
		if mid_w > 0.0 and _tex_plat_mid:
			draw_texture_rect(_tex_plat_mid, Rect2(rect.position.x + 48.0, rect.position.y, mid_w, 32.0), true)
	else:
		# Narrow wall / column
		if _tex_plat_mid:
			draw_texture_rect(_tex_plat_mid, Rect2(rect.position.x, rect.position.y, rect.size.x, 32.0), true)

	# 4. Subtle top beveled edge
	draw_line(Vector2(rect.position.x, rect.position.y + 0.5), Vector2(rect.end.x, rect.position.y + 0.5), Color(0.65, 0.72, 0.82, 0.8), 1.0)
	
	# 5. Deep bottom shadow into underground
	draw_rect(Rect2(rect.position.x, rect.end.y - 3.0, rect.size.x, 3.0), Color(0.02, 0.02, 0.04, 0.95))
