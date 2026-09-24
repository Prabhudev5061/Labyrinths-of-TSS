class_name PlayerAimState
extends PlayerState

@export var fire_cooldown: float = 0.35

var _cooldown_timer: float = 0.0
var _revolver_side: int = 0 # 0 for left, 1 for right (Arthur's Guns)

func enter() -> void:
	_cooldown_timer = 0.0
	player.velocity = Vector2.ZERO
	if player.animated_sprite:
		player.animated_sprite.play("Idle")

func physics_update(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
		
	# Released aim button
	if not Input.is_action_pressed("aim"):
		state_machine.change_state("Idle")
		return
		
	# Aim direction calculation
	var aim_direction := _calculate_aim_direction()
	if aim_direction.x != 0:
		player.facing_direction = sign(aim_direction.x)
		player.update_facing()
		
	# Fire input
	if Input.is_action_just_pressed("fire") and _cooldown_timer <= 0.0:
		_fire_projectile(aim_direction)
		
	player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
	if not player.is_on_floor():
		player.velocity.y += player.gravity * delta
	player.move_and_slide()

func _calculate_aim_direction() -> Vector2:
	if player.target_lock_system and player.target_lock_system.is_locked():
		var target: Node2D = player.target_lock_system.get_lock_target()
		if target and is_instance_valid(target):
			return (target.global_position - player.global_position).normalized()
			
	var mouse_pos := player.get_global_mouse_position()
	var to_mouse := (mouse_pos - player.global_position).normalized()
	if to_mouse.length() > 0.1:
		return to_mouse
	return Vector2.RIGHT if player.facing_direction > 0 else Vector2.LEFT

func _fire_projectile(direction: Vector2) -> void:
	var wpn: WeaponData = player.current_weapon
	if wpn == null:
		return
		
	var range_mult: float = player.get_effective_range_multiplier() if player.has_method("get_effective_range_multiplier") else 1.0
	var speed: float = (wpn.projectile_speed if wpn.projectile_speed > 0 else 500.0) * range_mult
	var stats: PlayerStats = player.get("player_stats")
	var atk_mult: float = player.get_effective_attack_multiplier() if player.has_method("get_effective_attack_multiplier") else 1.0
	var damage: float = DamagePipeline.calculate_damage(wpn, AttackData.AttackType.PROJECTILE, stats, atk_mult)
	var spawn_pos: Vector2 = player.global_position + Vector2(player.facing_direction * 14.0, -8.0)
	
	if wpn.weapon_type == WeaponData.WeaponType.ARTHURS_GUNS:
		# Dual firing alternating left and right muzzle positions
		var offset_y := -12.0 if _revolver_side == 0 else -4.0
		spawn_pos = player.global_position + Vector2(player.facing_direction * 16.0, offset_y)
		_revolver_side = 1 - _revolver_side
		_cooldown_timer = 0.18 / wpn.attack_speed
	else:
		_cooldown_timer = 0.45 / wpn.attack_speed
		
	player.spawn_ranged_projectile(spawn_pos, direction, speed, damage, wpn.weapon_type)
