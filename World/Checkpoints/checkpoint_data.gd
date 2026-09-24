class_name CheckpointData
extends Resource

@export var id: String = "shrine_01"
@export var display_name: String = "Shrine of Dawn"
@export var discovered: bool = false
@export var is_active: bool = false
@export var position: Vector2 = Vector2.ZERO

func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"discovered": discovered,
		"is_active": is_active,
		"position_x": position.x,
		"position_y": position.y,
	}

func from_dict(d: Dictionary) -> void:
	if d.has("id"): id = str(d["id"])
	if d.has("display_name"): display_name = str(d["display_name"])
	if d.has("discovered"): discovered = bool(d["discovered"])
	if d.has("is_active"): is_active = bool(d["is_active"])
	if d.has("position_x") and d.has("position_y"):
		position = Vector2(float(d["position_x"]), float(d["position_y"]))
