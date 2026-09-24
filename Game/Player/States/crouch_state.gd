class_name PlayerCrouchState
extends PlayerState

func enter() -> void:
	player.set_crouch_collision(true)
	if player.stealth_component:
		player.stealth_component.is_crouching = true
	if player.animated_sprite:
		player.animated_sprite.play("Crouch")

func exit() -> void:
	player.set_crouch_collision(false)
	if player.stealth_component:
		player.stealth_component.is_crouching = false

func physics_update(delta: float) -> void:
	if not player.is_on_floor():
		state_machine.change_state("Fall")
		return
		
	# Attack check: check for stealth attack or crouch attack
	if Input.is_action_just_pressed("attack"):
		if player.can_stealth_attack():
			state_machine.change_state("StealthAttack")
			return
		else:
			state_machine.change_state("Attack")
			return
			
	if Input.is_action_just_pressed("roll"):
		state_machine.change_state("Roll")
		return
		
	var move_input := Input.get_axis("move_left", "move_right")
	if abs(move_input) > 0.1:
		player.facing_direction = sign(move_input)
		player.update_facing()
		var target_vel: float = move_input * player.crouch_speed
		player.velocity.x = move_toward(player.velocity.x, target_vel, player.acceleration * delta)
		if player.animated_sprite and player.animated_sprite.sprite_frames.has_animation("CrouchWalk"):
			player.animated_sprite.play("CrouchWalk")
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
		if player.animated_sprite and player.animated_sprite.sprite_frames.has_animation("Crouch"):
			player.animated_sprite.play("Crouch")
			
	player.move_and_slide()
	
	# Stand-up check: only allow standing if crouch button released AND overhead space is clear!
	if not Input.is_action_pressed("crouch"):
		if player.can_stand_up():
			if abs(player.velocity.x) > 10.0:
				state_machine.change_state("Move")
			else:
				state_machine.change_state("Idle")
			return
		# If ceiling is obstructed, player remains trapped in crouch state!
