extends Node

@export var initial_level_scene: PackedScene = preload("res://World/Levels/level_baseline.tscn")

@onready var world: Node2D = $World
@onready var level_layer: Node2D = $World/LevelLayer
@onready var entity_layer: Node2D = $World/EntityLayer

var current_level: Node = null

func _ready() -> void:
	if initial_level_scene:
		load_level(initial_level_scene)

func load_level(level_scene: PackedScene) -> void:
	if current_level:
		current_level.queue_free()
		current_level = null
	
	if level_scene:
		current_level = level_scene.instantiate()
		level_layer.add_child(current_level)
