class_name PlayerBlockState
extends PlayerState

@export var block_move_speed: float = 60.0

func enter() -> void:
	player.is_blocking = true
	# Trigger timing-based parry window at the very beginning of the block action
	if player.parry_component:
		player.parry_component.trigger_parry_window()
	if player.animated_sprite:
		if player.animated_sprite.sprite_frames and player.animated_sprite.sprite_frames.has_animation("Block"):
			player.animated_sprite.play("Block")
		else:
			player.animated_sprite.play("Idle")

func exit() -> void:
	player.is_blocking = false

func physics_update(delta: float) -> void:
	if not player.is_on_floor():
		state_machine.change_state("Fall")
		return
		
	# Block button released: return to normal state
	if not Input.is_action_pressed("block") or not player.has_shield():
		state_machine.change_state("Idle")
		return
		
	# Slow tactical walk while guarding
	var move_input := Input.get_axis("move_left", "move_right")
	if abs(move_input) > 0.1:
		player.facing_direction = sign(move_input)
		player.update_facing()
		player.velocity.x = move_toward(player.velocity.x, move_input * block_move_speed, player.acceleration * delta)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
		
	player.move_and_slide()
