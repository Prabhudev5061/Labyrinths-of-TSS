class_name PlayerCamera
extends Camera2D

@export var max_shake_offset: float = 25.0

var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0
var _base_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	_base_offset = offset

func _process(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var damping: float = _shake_timer / _shake_duration if _shake_duration > 0.0 else 0.0
		var current_strength: float = minf(_shake_strength * damping, max_shake_offset)
		offset = _base_offset + Vector2(
			randf_range(-current_strength, current_strength),
			randf_range(-current_strength, current_strength)
		)
		if _shake_timer <= 0.0:
			offset = _base_offset
			_shake_strength = 0.0
			_shake_duration = 0.0

## Triggers a camera shake with the specified intensity and duration, decaying to zero.
func shake(strength: float, duration: float) -> void:
	if duration <= 0.0:
		return
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(_shake_duration, duration)
	_shake_timer = duration

## Immediately cancels any running camera shake and restores default offset.
func stop_shake() -> void:
	_shake_timer = 0.0
	_shake_strength = 0.0
	_shake_duration = 0.0
	offset = _base_offset
