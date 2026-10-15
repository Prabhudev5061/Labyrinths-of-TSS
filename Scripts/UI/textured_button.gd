@tool
class_name TexturedButton
extends Button

signal button_clicked

@export var button_text: String = "Button":
	set(value):
		button_text = value
		text = value

@export var flame_texture: Texture2D:
	set(value):
		flame_texture = value
		_update_flame_textures()

@export var flame_scale: Vector2 = Vector2(1.0, 1.0):
	set(value):
		flame_scale = value
		_update_flame_scales()

@export var tween_duration: float = 0.12
@export var hover_scale: Vector2 = Vector2(1.05, 1.05)
@export var pressed_scale: Vector2 = Vector2(0.97, 0.95)

var _left_flame: TextureRect
var _right_flame: TextureRect
var _scale_tween: Tween
var _flame_tween: Tween
var _is_selected: bool = false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	text = button_text
	_setup_flames()
	_update_pivot()
	
	if not Engine.is_editor_hint():
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
		focus_entered.connect(_on_focus_entered)
		focus_exited.connect(_on_focus_exited)
		button_down.connect(_on_button_down)
		button_up.connect(_on_button_up)
		pressed.connect(_on_pressed)
		resized.connect(_on_resized)
		
		_set_flames_active(has_focus())


func _setup_flames() -> void:
	_left_flame = get_node_or_null("LeftFlame") as TextureRect
	_right_flame = get_node_or_null("RightFlame") as TextureRect
	
	if _left_flame == null:
		_left_flame = TextureRect.new()
		_left_flame.name = "LeftFlame"
		_left_flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_left_flame)
	
	if _right_flame == null:
		_right_flame = TextureRect.new()
		_right_flame.name = "RightFlame"
		_right_flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_right_flame)
	
	if flame_texture == null and ResourceLoader.exists("res://Assets/UI/flame_icon.png"):
		flame_texture = load("res://Assets/UI/flame_icon.png")
	
	_update_flame_textures()
	_update_flame_positions()
	_update_flame_scales()
	_set_flames_active(false)


func _update_pivot() -> void:
	pivot_offset = size / 2.0


func _update_flame_textures() -> void:
	if _left_flame:
		_left_flame.texture = flame_texture
	if _right_flame:
		_right_flame.texture = flame_texture


func _update_flame_scales() -> void:
	if _left_flame:
		_left_flame.scale = flame_scale
	if _right_flame:
		_right_flame.scale = flame_scale


func _update_flame_positions() -> void:
	_update_pivot()
	if _left_flame and flame_texture:
		var tex_h = flame_texture.get_height() * flame_scale.y
		var tex_w = flame_texture.get_width() * flame_scale.x
		_left_flame.position = Vector2(-tex_w - 6.0, (size.y - tex_h) / 2.0)
	if _right_flame and flame_texture:
		var tex_h = flame_texture.get_height() * flame_scale.y
		_right_flame.position = Vector2(size.x + 6.0, (size.y - tex_h) / 2.0)


func _on_resized() -> void:
	_update_pivot()
	_update_flame_positions()


func _on_mouse_entered() -> void:
	if not disabled and not has_focus():
		# Hover grabs focus so only one button looks selected at a time
		grab_focus()


func _on_mouse_exited() -> void:
	pass


func _on_focus_entered() -> void:
	if disabled:
		return
	_is_selected = true
	_animate_scale(hover_scale)
	_set_flames_active(true)
	
	# AUDIO HOOK: play_button_hover_sfx()
	# SoundManager.play_sfx("button_hover")


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_VISIBILITY_CHANGED:
		if disabled or not is_visible_in_tree():
			_animate_scale(Vector2.ONE)
			_set_flames_active(false)
			if has_focus():
				release_focus()


func _exit_tree() -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	if _flame_tween and _flame_tween.is_valid():
		_flame_tween.kill()


func _on_focus_exited() -> void:
	_is_selected = false
	_animate_scale(Vector2.ONE)
	_set_flames_active(false)


func _on_button_down() -> void:
	if disabled:
		return
	_animate_scale(pressed_scale)


func _on_button_up() -> void:
	if disabled:
		return
	if has_focus():
		_animate_scale(hover_scale)
	else:
		_animate_scale(Vector2.ONE)


func _on_pressed() -> void:
	# AUDIO HOOK: play_button_click_sfx()
	# SoundManager.play_sfx("button_click")
	button_clicked.emit()


func _animate_scale(target: Vector2) -> void:
	_update_pivot()
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(self, "scale", target, tween_duration)


func _set_flames_active(active: bool) -> void:
	if _left_flame:
		_left_flame.visible = active
	if _right_flame:
		_right_flame.visible = active
	
	if _flame_tween and _flame_tween.is_valid():
		_flame_tween.kill()
	
	if active and is_inside_tree() and not Engine.is_editor_hint():
		_start_flame_flicker()


func _start_flame_flicker() -> void:
	_flame_tween = create_tween().set_loops()
	_flame_tween.tween_property(_left_flame, "modulate:a", 0.75, 0.12).from(1.0)
	_flame_tween.parallel().tween_property(_right_flame, "modulate:a", 0.75, 0.12).from(1.0)
	_flame_tween.tween_property(_left_flame, "modulate:a", 1.0, 0.12)
	_flame_tween.parallel().tween_property(_right_flame, "modulate:a", 1.0, 0.12)
