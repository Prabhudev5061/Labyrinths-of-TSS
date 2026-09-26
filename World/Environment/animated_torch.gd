class_name AnimatedTorch
extends Sprite2D

@export var fps: float = 8.0
var _timer: float = 0.0

func _ready() -> void:
	hframes = 4
	frame = randi() % 4

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= 1.0 / fps:
		_timer = 0.0
		frame = (frame + 1) % 4
