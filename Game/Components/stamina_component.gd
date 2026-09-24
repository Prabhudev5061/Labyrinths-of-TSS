class_name StaminaComponent
extends Node

signal stamina_changed(current: float, maximum: float)
signal stamina_exhausted

@export var max_stamina: float = 100.0:
	set(val):
		max_stamina = max(10.0, val)
		current_stamina = clamp(current_stamina, 0.0, max_stamina)
		stamina_changed.emit(current_stamina, max_stamina)

func set_max_stamina(val: float) -> void:
	max_stamina = val

@export var current_stamina: float = 100.0:
	set(val):
		current_stamina = clamp(val, 0.0, max_stamina)
		stamina_changed.emit(current_stamina, max_stamina)

@export var stamina_regen_rate: float = 35.0
@export var regen_delay: float = 0.75

var _delay_timer: float = 0.0

func _ready() -> void:
	current_stamina = max_stamina

func _physics_process(delta: float) -> void:
	if _delay_timer > 0.0:
		_delay_timer -= delta
	elif current_stamina < max_stamina:
		var prev := current_stamina
		current_stamina = min(max_stamina, current_stamina + (stamina_regen_rate * delta))
		if current_stamina != prev:
			stamina_changed.emit(current_stamina, max_stamina)

func has_stamina(amount: float) -> bool:
	return current_stamina >= amount

func consume_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
		
	if current_stamina < amount:
		return false
		
	current_stamina = max(0.0, current_stamina - amount)
	_delay_timer = regen_delay
	stamina_changed.emit(current_stamina, max_stamina)
	
	if current_stamina <= 0.0:
		stamina_exhausted.emit()
		
	return true

func restore_stamina(amount: float) -> void:
	if amount <= 0.0:
		return
	current_stamina = min(max_stamina, current_stamina + amount)
	stamina_changed.emit(current_stamina, max_stamina)

func reset() -> void:
	_delay_timer = 0.0
	current_stamina = max_stamina
