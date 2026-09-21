extends CanvasLayer

@onready var pause_ui: Control = $PauseUI

func _ready() -> void:
	pause_ui.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	var is_paused := not get_tree().paused
	get_tree().paused = is_paused
	pause_ui.visible = is_paused
