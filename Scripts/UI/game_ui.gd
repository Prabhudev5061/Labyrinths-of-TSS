class_name GameUI
extends CanvasLayer

const PauseMenuScript = preload("res://Scripts/UI/pause_menu.gd")

@onready var pause_menu: Control = $PauseMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
