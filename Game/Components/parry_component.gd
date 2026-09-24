class_name ParryComponent
extends Node

signal parry_window_started(duration: float)
signal parry_window_ended
signal parry_successful(attack_data: AttackData, attacker: Node2D)

@export var default_parry_window: float = 0.18

var _parry_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if _parry_timer > 0.0:
		_parry_timer -= delta
		if _parry_timer <= 0.0:
			_parry_timer = 0.0
			parry_window_ended.emit()

func trigger_parry_window(duration: float = -1.0) -> void:
	_parry_timer = duration if duration > 0.0 else default_parry_window
	parry_window_started.emit(_parry_timer)

func is_parry_active() -> bool:
	return _parry_timer > 0.0

func notify_parry(attack_data: AttackData, attacker: Node2D) -> void:
	_parry_timer = 0.0
	parry_successful.emit(attack_data, attacker)
