class_name HurtBox
extends Area2D

signal hit_received(damage: int, hit_position: Vector2, hit_direction: Vector2)

enum Team { PLAYER, ENEMY }

@export var team: Team = Team.ENEMY

func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	
func _ready() -> void:
	area_entered.connect(_on_area_entered)
	var root_node = owner if owner != null else get_parent()
	if root_node != null and (root_node.is_in_group("player") or root_node.name == "Player"):
		team = Team.PLAYER

func set_active(active: bool) -> void:
	set_deferred("monitoring", active)
	set_deferred("monitorable", active)
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", !active)

func _on_area_entered(hitbox: HitBox) -> void:
	if hitbox == null or not hitbox.is_active:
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
	
	# Prevent friendly fire between entities on the same team
	if hitbox.team == team:
		return
	
	# Prevent duplicate hits within the same attack swing
	if hitbox.has_method("can_damage") and not hitbox.can_damage(target):
		return
	
	# Record damage source metadata on target
	target.set("last_damage_source_team", hitbox.team)
	target.set("last_damage_source", attacker)
	
	# Calculate hit position and direction away from attacker
	var attacker_pos = attacker.global_position if attacker != null else hitbox.global_position
	var hit_dir = (target.global_position - attacker_pos).normalized()
	if hit_dir == Vector2.ZERO:
		var facing_val = target.get("facing")
		if facing_val != null and facing_val is int:
			hit_dir = Vector2(-facing_val, 0).normalized()
		else:
			hit_dir = Vector2.RIGHT
	
	var hit_pos = (target.global_position + hitbox.global_position) * 0.5
	
	if target.has_method("take_damage"):
		target.take_damage(hitbox.damage, hit_pos, hit_dir)
		hit_received.emit(hitbox.damage, hit_pos, hit_dir)
		if hitbox.has_method("register_hit"):
			hitbox.register_hit(target)
