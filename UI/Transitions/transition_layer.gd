extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

func _ready() -> void:
	color_rect.modulate.a = 0.0
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

func fade_out(duration: float = 0.3) -> Tween:
	var tween := create_tween()
	tween.tween_property(color_rect, "modulate:a", 1.0, duration)
	return tween

func fade_in(duration: float = 0.3) -> Tween:
	var tween := create_tween()
	tween.tween_property(color_rect, "modulate:a", 0.0, duration)
	return tween
