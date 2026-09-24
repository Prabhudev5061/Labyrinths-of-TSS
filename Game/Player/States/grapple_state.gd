class_name PlayerGrappleState
extends PlayerState

func enter() -> void:
	if player.animated_sprite:
		player.animated_sprite.play("Jump")

func physics_update(delta: float) -> void:
	if not player.grappling_hook or not player.grappling_hook.is_connected:
		state_machine.change_state("Fall")
		return
		
	# Apply physical pull towards anchor
	player.grappling_hook.apply_grapple_physics(delta)
	player.move_and_slide()
	
	# Release hook on jump or grapple press
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("grapple"):
		player.grappling_hook.release_hook()
		# Add a slight release hop to preserve airborne mobility
		player.velocity.y = min(player.velocity.y, -140.0)
		state_machine.change_state("Fall")
		return
		
	if player.is_on_floor() and player.velocity.y >= 0.0:
		player.grappling_hook.release_hook()
		state_machine.change_state("Idle")
