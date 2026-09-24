class_name HealthComponent
extends Node

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, attacker: Node2D)
signal healed(amount: float)
signal died

@export var max_health: float = 100.0:
	set(val):
		max_health = max(1.0, val)
		current_health = clamp(current_health, 0.0, max_health)
		health_changed.emit(current_health, max_health)

@export var current_health: float = 100.0:
	set(val):
		current_health = clamp(val, 0.0, max_health)
		health_changed.emit(current_health, max_health)

var is_dead: bool = false

func _ready() -> void:
	current_health = max_health

func is_alive() -> bool:
	return not is_dead and current_health > 0.0

func take_damage(amount: float, attacker: Node2D = null) -> float:
	if not is_alive() or amount <= 0.0:
		return 0.0
	
	var actual_damage: float = min(current_health, amount)
	current_health -= actual_damage
	damaged.emit(actual_damage, attacker)
	
	if current_health <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
		
	return actual_damage

func heal(amount: float) -> void:
	if not is_alive() or amount <= 0.0:
		return
	var before: float = current_health
	current_health = min(max_health, current_health + amount)
	healed.emit(current_health - before)

func reset() -> void:
	is_dead = false
	current_health = max_health
