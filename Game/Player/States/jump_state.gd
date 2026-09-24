class_name PlayerJumpState
extends PlayerState

func enter() -> void:
	player.velocity.y = player.jump_velocity
	if player.animated_sprite:
		player.animated_sprite.play("Jump")

func physics_update(delta: float) -> void:
	# Variable jump height: release early cuts upward boost
	if Input.is_action_just_released("jump") and player.velocity.y < 0.0:
		player.velocity.y *= player.jump_cut_multiplier
		
	# Apply standard gravity
	player.velocity.y += player.gravity * delta
	
	# Mid-air horizontal movement / air control
	var move_input := Input.get_axis("move_left", "move_right")
	if abs(move_input) > 0.1:
		player.facing_direction = sign(move_input)
		player.update_facing()
		var target_vel: float = move_input * player.move_speed
		player.velocity.x = move_toward(player.velocity.x, target_vel, player.air_acceleration * delta)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, player.air_friction * delta)
		
	player.move_and_slide()
	
	# Mid-air attack: check if plunging attack is possible
	if Input.is_action_just_pressed("attack"):
		if player.can_plunging_attack():
			state_machine.change_state("PlungingAttack")
			return
			
	if Input.is_action_just_pressed("grapple"):
		if player.grappling_hook and player.grappling_hook.fire_hook():
			state_machine.change_state("Grapple")
			return
			
	if player.velocity.y >= 0.0:
		state_machine.change_state("Fall")
		return
		
	if player.is_on_floor():
		state_machine.change_state("Idle")
