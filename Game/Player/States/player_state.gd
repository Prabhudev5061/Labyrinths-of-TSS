class_name PlayerState
extends Node

var player: CharacterBody2D = null
var state_machine: Node = null

func setup(p_player: CharacterBody2D, p_state_machine: Node) -> void:
	player = p_player
	state_machine = p_state_machine

func enter() -> void:
	pass

func exit() -> void:
	pass

func update(_delta: float) -> void:
	pass

func physics_update(_delta: float) -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass
