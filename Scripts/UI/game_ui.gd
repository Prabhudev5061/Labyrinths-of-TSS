class_name GameUI
extends CanvasLayer

const PauseMenuScript = preload("res://Scripts/UI/pause_menu.gd")

@onready var pause_menu: Control = $PauseMenu
@onready var player_hud: Control = $PlayerHUD
@onready var level_complete: Control = $LevelComplete


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
