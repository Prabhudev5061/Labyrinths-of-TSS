class_name HurtBox
extends Area2D

func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	
func _ready() -> void:
	area_entered.connect(_on_area_entered)

func set_active(active: bool) -> void:
	set_deferred("monitoring", active)
	set_deferred("monitorable", active)
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", !active)

func _on_area_entered(hitbox: HitBox) -> void:
	if hitbox == null:
		return
	
	var target = owner if (owner and owner.has_method("take_damage")) else get_parent()
	if target == null:
		return
	
	if target.get("IsDead") == true:
		return
	
	var attacker = hitbox.owner if (hitbox.owner and hitbox.owner.has_method("take_damage")) else hitbox.get_parent()
	
	# Prevent self-damage
	if attacker == target:
		return
	
	# Prevent friendly fire between enemies / same team
	if attacker != null and _is_same_team(attacker, target):
		return
	
	# Prevent duplicate hits within the same attack swing
	if hitbox.has_method("can_damage") and not hitbox.can_damage(target):
		return
	
	if target.has_method("take_damage"):
		target.take_damage(hitbox.damage)
		if hitbox.has_method("register_hit"):
			hitbox.register_hit(target)

func _is_same_team(attacker: Node, target: Node) -> bool:
	var attacker_is_player = attacker.name == "Player"
	var target_is_player = target.name == "Player"
	return attacker_is_player == target_is_player
