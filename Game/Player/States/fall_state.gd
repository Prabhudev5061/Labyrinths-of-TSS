class_name PlayerFallState
extends PlayerState

var coyote_timer: float = 0.0

func enter() -> void:
	if player.animated_sprite:
		player.animated_sprite.play("Fall")
	coyote_timer = player.coyote_time

func physics_update(delta: float) -> void:
	if coyote_timer > 0.0:
		coyote_timer -= delta
		if Input.is_action_just_pressed("jump"):
			state_machine.change_state("Jump")
			return
			
	# Snappy falling gravity multiplier
	player.velocity.y += player.gravity * player.fall_gravity_multiplier * delta
	player.velocity.y = min(player.velocity.y, player.max_fall_speed)
	
	# Horizontal air control
	var move_input := Input.get_axis("move_left", "move_right")
	if abs(move_input) > 0.1:
		player.facing_direction = sign(move_input)
		player.update_facing()
		var target_vel: float = move_input * player.move_speed
		player.velocity.x = move_toward(player.velocity.x, target_vel, player.air_acceleration * delta)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, player.air_friction * delta)
		
	player.move_and_slide()
	
	# Plunging attack check: if descending and attack pressed
	if Input.is_action_just_pressed("attack"):
		if player.can_plunging_attack():
			state_machine.change_state("PlungingAttack")
			return
			
	if Input.is_action_just_pressed("grapple"):
		if player.grappling_hook and player.grappling_hook.fire_hook():
			state_machine.change_state("Grapple")
			return
			
	if player.is_on_floor():
		if abs(player.velocity.x) > 10.0:
			state_machine.change_state("Move")
		else:
			state_machine.change_state("Idle")
