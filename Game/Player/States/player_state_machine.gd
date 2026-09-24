class_name PlayerStateMachine
extends Node

signal state_changed(from_state: String, to_state: String)

@export var initial_state: PlayerState = null

var current_state: PlayerState = null
var states: Dictionary = {}
var player: CharacterBody2D = null

func initialize(p_player: CharacterBody2D) -> void:
	player = p_player
	for child in get_children():
		if child is PlayerState:
			states[child.name.to_lower()] = child
			child.setup(player, self)
			
	if initial_state:
		current_state = initial_state
		current_state.enter()

func change_state(new_state_name: String) -> void:
	var key := new_state_name.to_lower()
	if not states.has(key):
		push_warning("PlayerStateMachine: State '%s' not found" % new_state_name)
		return
		
	var new_state: PlayerState = states[key]
	if current_state == new_state:
		return
		
	var from_name: String = String(current_state.name) if current_state else ""
	if current_state:
		current_state.exit()
		
	current_state = new_state
	current_state.enter()
	state_changed.emit(from_name, current_state.name)

func physics_update(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)

func update(delta: float) -> void:
	if current_state:
		current_state.update(delta)

func handle_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)

func get_current_state_name() -> String:
	return String(current_state.name) if current_state else "None"
