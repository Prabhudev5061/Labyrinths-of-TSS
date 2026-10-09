extends Node

signal coin_collected(collected: int, total: int)
signal all_coins_collected

## Per-level data dictionary: { level_path: { "collected": int, "total": int } }
var _levels: Dictionary = {}
var _current_level_path: String = ""
var _all_coins_notified: bool = false


func _ready() -> void:
	# Recount coins when a scene is loaded/reloaded
	call_deferred("_setup_level")


## Scans the active scene, counts coins, and resets collected count.
func _setup_level() -> void:
	var current = get_tree().current_scene
	if current == null:
		return
	
	_current_level_path = _get_active_level_id()
	_all_coins_notified = false
	reset_level(_current_level_path)


## Resets the specified level's collected count to 0 and recalculates total from group 'coin'.
func reset_level(level_id: String = "") -> void:
	if level_id == "":
		level_id = _get_active_level_id()
	
	# Coins in tree are counted automatically from the 'coin' group
	var coins = get_tree().get_nodes_in_group("coin")
	var total_count: int = coins.size()
	
	_levels[level_id] = {
		"collected": 0,
		"total": total_count
	}
	_all_coins_notified = false
	
	coin_collected.emit(0, total_count)


## Called by a coin when collected.
func collect_coin(_coin_node: Node, amount: int = 1) -> void:
	var level_id: String = _get_active_level_id()
	if not _levels.has(level_id):
		reset_level(level_id)
	
	var data = _levels[level_id]
	data["collected"] += amount
	coin_collected.emit(data["collected"], data["total"])
	
	# LEVEL COMPLETION CHECK:
	# Here is where you can trigger a level-exit gate, unlock a door, or show a win screen:
	# e.g.: if is_level_complete(level_id): show_level_complete_modal()
	if data["total"] > 0 and data["collected"] >= data["total"]:
		if not _all_coins_notified:
			_all_coins_notified = true
			all_coins_collected.emit()


## Returns the number of coins collected in the specified level (or current level).
func get_collected(level_id: String = "") -> int:
	if level_id == "":
		level_id = _get_active_level_id()
	if _levels.has(level_id):
		return _levels[level_id]["collected"]
	return 0


## Returns the total number of coins in the specified level (or current level).
func get_total(level_id: String = "") -> int:
	if level_id == "":
		level_id = _get_active_level_id()
	if _levels.has(level_id):
		return _levels[level_id]["total"]
	return 0


## Returns true if all coins in the specified level have been collected.
func is_level_complete(level_id: String = "") -> bool:
	if level_id == "":
		level_id = _get_active_level_id()
	if _levels.has(level_id):
		var total: int = _levels[level_id]["total"]
		var collected: int = _levels[level_id]["collected"]
		return total > 0 and collected >= total
	return false


func _get_active_level_id() -> String:
	if _current_level_path != "":
		return _current_level_path
	var current = get_tree().current_scene
	if current != null:
		return current.scene_file_path if current.scene_file_path != "" else current.name
	return "default_level"
