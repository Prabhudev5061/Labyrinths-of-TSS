extends Node

@export var initial_level_scene: PackedScene = preload("res://World/Levels/level_mechanics_test.tscn")
@export var player_scene: PackedScene = preload("res://Game/Player/player.tscn")
@export var hud_scene: PackedScene = preload("res://UI/HUD/player_hud.tscn")

@onready var world: Node2D = $World
@onready var level_layer: Node2D = $World/LevelLayer
@onready var entity_layer: Node2D = $World/EntityLayer
@onready var ui_layer: CanvasLayer = $UI
@onready var debug_layer: CanvasLayer = $DebugLayer

var current_level: Node = null
var current_player: Player = null
var current_hud: PlayerHUD = null

func _ready() -> void:
	if initial_level_scene:
		load_level(initial_level_scene)

func load_level(level_scene: PackedScene) -> void:
	if current_player:
		current_player.queue_free()
		current_player = null
		
	if current_hud:
		current_hud.queue_free()
		current_hud = null
		
	if current_level:
		current_level.queue_free()
		current_level = null
	
	if level_scene:
		current_level = level_scene.instantiate()
		level_layer.add_child(current_level)
		
		# Spawn player at level spawn point
		if player_scene:
			current_player = player_scene.instantiate() as Player
			var spawn_pos: Vector2 = Vector2(100, 200)
			if current_level.has_method("get_spawn_position"):
				spawn_pos = current_level.get_spawn_position()
			current_player.global_position = spawn_pos
			entity_layer.add_child(current_player)
			
			# Setup HUD
			if hud_scene:
				current_hud = hud_scene.instantiate() as PlayerHUD
				add_child(current_hud)
				current_hud.setup(current_player)
				
			# Connect Debug Overlay
			if debug_layer and debug_layer.has_method("set_player"):
				debug_layer.set_player(current_player)
