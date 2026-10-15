class_name HitBox
extends Area2D

signal hit_landed(target: Node)

enum Team { PLAYER, ENEMY }

@export var team: Team = Team.ENEMY
@export var damage := 10

var is_active: bool = false
var _damaged_targets: Array[Node] = []

func _init() -> void:
	collision_layer = 2
	collision_mask = 0

func _ready() -> void:
	area_exited.connect(_on_area_exited)
	set_active(false)
	var root_node = owner if owner != null else get_parent()
	if root_node != null and (root_node.is_in_group("player") or root_node.name == "Player"):
		team = Team.PLAYER

func set_active(active: bool) -> void:
	is_active = active
	set_deferred("monitoring", active)
	set_deferred("monitorable", active)
	if not active:
		_damaged_targets.clear()
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", !active)

func can_damage(target: Node) -> bool:
	return not _damaged_targets.has(target)

func register_hit(target: Node) -> void:
	if not _damaged_targets.has(target):
		_damaged_targets.append(target)
		hit_landed.emit(target)

func _on_area_exited(area: Area2D) -> void:
	if area is HurtBox:
		var target = area.owner if (area.owner and area.owner.has_method("take_damage")) else area.get_parent()
		if target and _damaged_targets.has(target):
			_damaged_targets.erase(target)
