class_name PlayerDeadState
extends PlayerState

func enter() -> void:
	player.velocity = Vector2.ZERO
	if player.animated_sprite and player.animated_sprite.sprite_frames.has_animation("Death"):
		player.animated_sprite.play("Death")
	# Turn off collision with enemies/attacks
	if player.hurtbox_component:
		player.hurtbox_component.set_deferred("monitoring", false)
		player.hurtbox_component.set_deferred("monitorable", false)

func physics_update(delta: float) -> void:
	if not player.is_on_floor():
		player.velocity.y += player.gravity * delta
		player.move_and_slide()
