class_name PlayerMoveState
extends PlayerState

func enter() -> void:
	if player.animated_sprite:
		player.animated_sprite.play("Run")

func physics_update(delta: float) -> void:
	if not player.is_on_floor():
		state_machine.change_state("Fall")
		return
		
	var move_input := Input.get_axis("move_left", "move_right")
	
	if Input.is_action_just_pressed("jump"):
		state_machine.change_state("Jump")
		return
		
	if Input.is_action_pressed("crouch"):
		state_machine.change_state("Crouch")
		return
		
	if Input.is_action_just_pressed("roll"):
		state_machine.change_state("Roll")
		return
		
	if Input.is_action_just_pressed("attack"):
		state_machine.change_state("Attack")
		return
		
	if Input.is_action_just_pressed("heavy_attack"):
		state_machine.change_state("HeavyAttack")
		return
		
	if Input.is_action_pressed("block") and player.has_shield():
		state_machine.change_state("Block")
		return
		
	if Input.is_action_pressed("aim") and player.current_weapon and player.current_weapon.category == WeaponData.Category.RANGED:
		state_machine.change_state("Aim")
		return
		
	if Input.is_action_just_pressed("grapple"):
		if player.grappling_hook and player.grappling_hook.fire_hook():
			state_machine.change_state("Grapple")
			return
			
	if abs(move_input) > 0.1:
		player.facing_direction = sign(move_input)
		player.update_facing()
		var target_vel: float = move_input * player.get_effective_move_speed()
		player.velocity.x = move_toward(player.velocity.x, target_vel, player.acceleration * delta)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
		if abs(player.velocity.x) < 5.0:
			state_machine.change_state("Idle")
			return
			
	player.move_and_slide()
