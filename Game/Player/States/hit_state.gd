class_name PlayerHitState
extends PlayerState

@export var hit_stun_duration: float = 0.25

var _timer: float = 0.0

func enter() -> void:
	_timer = 0.0
	if player.animated_sprite and player.animated_sprite.sprite_frames.has_animation("Hit"):
		player.animated_sprite.play("Hit")

func physics_update(delta: float) -> void:
	_timer += delta
	player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
	if not player.is_on_floor():
		player.velocity.y += player.gravity * delta
	player.move_and_slide()
	
	if _timer >= hit_stun_duration:
		if player.is_on_floor():
			state_machine.change_state("Idle")
		else:
			state_machine.change_state("Fall")
