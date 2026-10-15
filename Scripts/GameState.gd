extends Node

signal coin_collected(collected: int, total: int)
signal all_coins_collected
signal wallet_changed(new_amount: int)

enum BuffType { HEALTH, ATTACK, MOVEMENT }
signal secret_found(buff_type: BuffType)

## Star calculation tunables
@export var coin_threshold_3_stars: float = 1.0   # 100% of coins
@export var coin_threshold_2_stars: float = 0.66  # 66% of coins
@export var secrets_total: int = 3

## Per-level data dictionary: { level_path: { "collected": int, "total": int } }
var _levels: Dictionary = {}
var _current_level_path: String = ""
var _all_coins_notified: bool = false
var _setup_queued: bool = false

## Death and Secret tracking
var _deaths: Dictionary = {}
var _secrets: Dictionary = {}
var _restarting_after_death: bool = false


func _ready() -> void:
	# Recount coins when a scene is loaded/reloaded
	get_tree().root.child_entered_tree.connect(_on_root_child_entered)
	_queue_setup_level()


func _on_root_child_entered(node: Node) -> void:
	if node == self:
		return
	if node.owner != null:
		return
	
	var level_id: String = node.scene_file_path if node.scene_file_path != "" else String(node.name)
	if _levels.has(level_id):
		_levels[level_id]["collected"] = 0
		_levels[level_id]["wallet"] = 0
		wallet_changed.emit(0)
	_all_coins_notified = false
	
	# Death count persistence check
	if _restarting_after_death:
		# Restarting after death: keep existing death count for level, reset restart flag
		_restarting_after_death = false
	else:
		# Fresh level entry: reset death count and secrets
		_deaths[level_id] = 0
		_secrets[level_id] = []
		
	_queue_setup_level()


func _queue_setup_level() -> void:
	if not _setup_queued:
		_setup_queued = true
		call_deferred("_deferred_setup_level")


func _deferred_setup_level() -> void:
	_setup_queued = false
	_setup_level()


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
		"total": total_count,
		"wallet": 0
	}
	_all_coins_notified = false
	
	coin_collected.emit(0, total_count)
	wallet_changed.emit(0)


## Called by a coin when collected.
func collect_coin(_coin_node: Node, amount: int = 1) -> void:
	var level_id: String = _get_active_level_id()
	if not _levels.has(level_id):
		reset_level(level_id)
	
	var data = _levels[level_id]
	data["collected"] += amount
	data["wallet"] = data.get("wallet", 0) + amount
	coin_collected.emit(data["collected"], data["total"])
	wallet_changed.emit(data["wallet"])
	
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


## Returns the spendable coin wallet amount for the specified level (or current level).
func get_wallet(level_id: String = "") -> int:
	if level_id == "":
		level_id = _get_active_level_id()
	if _levels.has(level_id):
		return _levels[level_id].get("wallet", 0)
	return 0


## Adds coins directly to the spendable wallet.
func add_to_wallet(amount: int, level_id: String = "") -> void:
	if level_id == "":
		level_id = _get_active_level_id()
	if not _levels.has(level_id):
		reset_level(level_id)
	_levels[level_id]["wallet"] = _levels[level_id].get("wallet", 0) + amount
	wallet_changed.emit(_levels[level_id]["wallet"])


## Spends coins from the level wallet. Returns true if successful, false if insufficient coins.
func spend_coins(amount: int, level_id: String = "") -> bool:
	if level_id == "":
		level_id = _get_active_level_id()
	if not _levels.has(level_id):
		return false
	var current_wallet: int = _levels[level_id].get("wallet", 0)
	if current_wallet >= amount:
		_levels[level_id]["wallet"] = current_wallet - amount
		wallet_changed.emit(_levels[level_id]["wallet"])
		return true
	return false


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


# ============================================================
# DEATH & SECRETS TRACKING
# ============================================================

## Records a death for the active level. Survives the subsequent scene reload.
func record_death(level_id: String = "") -> void:
	if level_id == "":
		level_id = _get_active_level_id()
	_restarting_after_death = true
	_deaths[level_id] = _deaths.get(level_id, 0) + 1


## Returns the death count for the specified level.
func get_deaths(level_id: String = "") -> int:
	if level_id == "":
		level_id = _get_active_level_id()
	return _deaths.get(level_id, 0)


## Records finding a secret buff in the level. No duplicates.
func record_secret(buff_type: BuffType, level_id: String = "") -> void:
	if level_id == "":
		level_id = _get_active_level_id()
	if not _secrets.has(level_id):
		_secrets[level_id] = []
	if not _secrets[level_id].has(buff_type):
		_secrets[level_id].append(buff_type)
		secret_found.emit(buff_type)


## Returns the list of discovered secret buffs for the level.
func get_secrets(level_id: String = "") -> Array:
	if level_id == "":
		level_id = _get_active_level_id()
	if _secrets.has(level_id):
		return _secrets[level_id]
	return []


## Computes star counts for the level: { "secrets": int, "coins": int, "one_shot": int }
func compute_stars(level_id: String = "") -> Dictionary:
	if level_id == "":
		level_id = _get_active_level_id()
	
	# 1. Coins column
	var coin_stars: int = 0
	var collected = get_collected(level_id)
	var total = get_total(level_id)
	if total > 0:
		var ratio = float(collected) / float(total)
		if ratio >= coin_threshold_3_stars or collected >= total:
			coin_stars = 3
		elif ratio >= coin_threshold_2_stars:
			coin_stars = 2
		elif collected >= 1:
			coin_stars = 1
	
	# 2. Secrets column
	var secret_stars: int = 0
	if _secrets.has(level_id):
		secret_stars = mini(_secrets[level_id].size(), secrets_total)
	
	# 3. One Shot Kill column (3 if deaths == 0, else 0)
	var deaths = _deaths.get(level_id, 0)
	var one_shot_stars: int = 3 if deaths == 0 else 0
	
	return {
		"secrets": secret_stars,
		"coins": coin_stars,
		"one_shot": one_shot_stars
	}


func _get_active_level_id() -> String:
	var current = get_tree().current_scene
	if current != null:
		var path: String = current.scene_file_path if current.scene_file_path != "" else String(current.name)
		if path != "":
			return path
	if _current_level_path != "":
		return _current_level_path
	return "default_level"
