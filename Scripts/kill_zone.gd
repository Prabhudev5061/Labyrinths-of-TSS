@tool
class_name KillZone
extends Area2D

@export_group("Void Configuration")
## If true, automatically computes void_y from the TileMapLayer's lowest ground tile + margin_below_ground.
@export var auto_fit_to_level: bool = true:
	set(val):
		auto_fit_to_level = val
		if not _updating_bounds:
			_update_bounds()
			queue_redraw()

## Vertical Y position of the void plane. When auto_fit_to_level is true, this is automatically computed.
@export var void_y: float = 340.0:
	set(val):
		void_y = val
		if not _updating_bounds:
			_update_bounds()
			queue_redraw()

## Distance in pixels below the lowest ground tile when auto-fitting.
@export var margin_below_ground: float = 52.0:
	set(val):
		margin_below_ground = val
		if not _updating_bounds:
			_update_bounds()
			queue_redraw()

@export_group("Editor Preview")
## Width of the editor visual preview box.
@export var preview_width: float = 1600.0:
	set(val):
		preview_width = val
		if not _updating_bounds:
			_update_bounds()
			queue_redraw()

## Horizontal margin extending beyond TileMapLayer bounds for the editor preview.
@export var preview_margin_x: float = 300.0:
	set(val):
		preview_margin_x = val
		if not _updating_bounds:
			_update_bounds()
			queue_redraw()

## Visual depth (thickness) drawn below the boundary line in the editor preview.
@export var preview_depth: float = 120.0:
	set(val):
		preview_depth = val
		if not _updating_bounds:
			_update_bounds()
			queue_redraw()

@export_group("Debug")
## If true, renders the void preview area in-game. (In editor, preview is always active).
@export var debug_draw: bool = false:
	set(val):
		debug_draw = val
		queue_redraw()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _preview_size: Vector2 = Vector2(1600.0, 120.0)
var _updating_bounds: bool = false


func _ensure_references() -> void:
	if collision_shape == null:
		collision_shape = get_node_or_null("CollisionShape2D")


func _ready() -> void:
	_ensure_references()
	# Layer 0 (none), Mask 1 (detects Player and Enemy bodies on Layer 1)
	collision_layer = 0
	collision_mask = 1
	
	if not Engine.is_editor_hint():
		if not body_entered.is_connected(_on_body_entered):
			body_entered.connect(_on_body_entered)
	
	_update_bounds()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_update_bounds()


func _update_bounds() -> void:
	if _updating_bounds:
		return
	_updating_bounds = true
	
	var width: float = preview_width
	var center_x: float = global_position.x
	
	if auto_fit_to_level:
		var tml: TileMapLayer = _find_tilemap_layer()
		if tml != null:
			var rect: Rect2i = tml.get_used_rect()
			var tile_size: Vector2i = tml.tile_set.tile_size if tml.tile_set else Vector2i(16, 16)
			
			# Horizontal extent for editor preview
			var world_min_x: float = tml.global_position.x + rect.position.x * tile_size.x - preview_margin_x
			var world_max_x: float = tml.global_position.x + (rect.position.x + rect.size.x) * tile_size.x + preview_margin_x
			width = maxf(preview_width, world_max_x - world_min_x)
			center_x = (world_min_x + world_max_x) * 0.5
			
			# Vertical void line Y position (lowest ground tile + margin)
			var lowest_ground_y: float = tml.global_position.y + (rect.position.y + rect.size.y) * tile_size.y
			var target_y: float = lowest_ground_y + margin_below_ground
			if not is_equal_approx(void_y, target_y):
				void_y = target_y
	
	_preview_size = Vector2(width, preview_depth)
	
	_ensure_references()
	if collision_shape:
		if not collision_shape.shape is WorldBoundaryShape2D:
			var wb: WorldBoundaryShape2D = WorldBoundaryShape2D.new()
			wb.normal = Vector2.UP
			wb.distance = 0.0
			collision_shape.shape = wb
		else:
			var wb: WorldBoundaryShape2D = collision_shape.shape as WorldBoundaryShape2D
			wb.normal = Vector2.UP
			wb.distance = 0.0
		collision_shape.position = Vector2.ZERO
	
	global_position = Vector2(center_x, void_y)
	queue_redraw()
	_updating_bounds = false


func _find_tilemap_layer() -> TileMapLayer:
	var current: Node = get_parent()
	while current != null:
		var tml: Node = current.find_child("TileMapLayer", true, false)
		if tml != null and tml is TileMapLayer:
			return tml as TileMapLayer
		current = current.get_parent()
	return null


func _on_body_entered(body: Node2D) -> void:
	if body == null or not is_instance_valid(body):
		return
	
	if body.is_in_group("player"):
		# Ignore player if already dead or reloading
		if "IsDead" in body and body.IsDead:
			return
		
		# Trigger void death flow immediately (bypassing invincibility)
		if body.has_method("take_void_damage"):
			body.take_void_damage()
		elif body.has_method("restart_level"):
			body.restart_level()
	elif body.is_in_group("ally"):
		if body.has_method("recover_from_void"):
			body.recover_from_void()
	elif body.is_in_group("enemy"):
		# Quietly free enemies that fall into the abyss without playing blood or death effects
		body.queue_free()


func _draw() -> void:
	if not Engine.is_editor_hint() and not debug_draw:
		return
	
	var half_w: float = _preview_size.x * 0.5
	var rect: Rect2 = Rect2(-half_w, 0.0, _preview_size.x, _preview_size.y)
	
	# Solid line marking the boundary plane
	draw_line(Vector2(-half_w, 0.0), Vector2(half_w, 0.0), Color(1.0, 0.2, 0.2, 0.9), 2.0)
	
	# Translucent red fill below the boundary
	draw_rect(rect, Color(1.0, 0.1, 0.1, 0.25), true)
	# Red outline border for the preview area
	draw_rect(rect, Color(1.0, 0.2, 0.2, 0.7), false, 1.5)
	
	# Label indicator centered below the boundary line
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-110.0, 22.0),
		"[ KILL ZONE / VOID (INFINITE) ]",
		HORIZONTAL_ALIGNMENT_CENTER,
		-1,
		13,
		Color(1.0, 1.0, 1.0, 0.9)
	)
