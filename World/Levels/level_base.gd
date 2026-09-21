extends Node2D
class_name LevelBase

@onready var player_spawn: Marker2D = $PlayerSpawn if has_node("PlayerSpawn") else null

func get_spawn_position() -> Vector2:
	if player_spawn:
		return player_spawn.global_position
	return Vector2.ZERO
