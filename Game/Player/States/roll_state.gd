class_name PlayerRollState
extends PlayerState

@export var roll_duration: float = 0.46
@export var roll_startup: float = 0.06
@export var roll_iframe_duration: float = 0.28
@export var roll_speed: float = 240.0

var _timer: float = 0.0
var _roll_direction: float = 1.0
var _iframes_triggered: bool = false
var _iframes_ended: bool = false

func enter() -> void:
	if player.stamina_component and not player.stamina_component.consume_stamina(20.0):
		state_machine.change_state("Idle")
		return
		
	_timer = 0.0
	_iframes_triggered = false
	_iframes_ended = false
	
	# Determine direction from input or facing direction
	var move_input := Input.get_axis("move_left", "move_right")
	if abs(move_input) > 0.1:
		_roll_direction = sign(move_input)
	else:
		_roll_direction = player.facing_direction
		
	player.facing_direction = _roll_direction
	player.update_facing()
	
	if player.animated_sprite:
		player.animated_sprite.play("Roll")

func exit() -> void:
	# Ensure invulnerability is definitely turned off if exited early
	if player.invulnerability_component:
		player.invulnerability_component.set_invulnerable(false)

func physics_update(delta: float) -> void:
	_timer += delta
	
	# 1. Startup phase (vulnerable)
	if _timer >= roll_startup and not _iframes_triggered:
		_iframes_triggered = true
		if player.invulnerability_component:
			player.invulnerability_component.set_invulnerable(true)
			
	# 2. I-Frames phase ends (enters recovery phase, vulnerable again)
	if _timer >= (roll_startup + roll_iframe_duration) and not _iframes_ended:
		_iframes_ended = true
		if player.invulnerability_component:
			player.invulnerability_component.set_invulnerable(false)
			
	# Apply physics horizontal roll velocity
	player.velocity.x = _roll_direction * roll_speed
	if not player.is_on_floor():
		player.velocity.y += player.gravity * delta
		
	player.move_and_slide()
	
	# 3. Roll finished
	if _timer >= roll_duration:
		if player.is_on_floor():
			var move_input := Input.get_axis("move_left", "move_right")
			if abs(move_input) > 0.1:
				state_machine.change_state("Move")
			else:
				state_machine.change_state("Idle")
		else:
			state_machine.change_state("Fall")
