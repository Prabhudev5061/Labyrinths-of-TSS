extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(is_void: bool)
signal health_changed(current_health: int, max_health: int)

enum State { IDLE, RUN, JUMP, FALL, ATTACK, HIT, DODGE, GRAPPLE, DEAD }

#region Player Variables
#Nodes
@onready var Sprite = $AnimatedSprite2D
@onready var Collision = $CollisionShape2D
@onready var hit_box = $HitBox
@onready var hit_box_collision = $HitBox/CollisionShape2D
@onready var hurt_box = $HurtBox
@onready var grapple_control = get_node_or_null("GrappleControl")
@onready var camera = get_node_or_null("Camera2D")
@onready var interaction_area: Area2D = get_node_or_null("InteractionArea")

var is_grappling = false

#Physics Variables
const RunSpeed = 150
const Acceleration = 20
const Gravity = 900
const JumpVelocity = -300
const MaxJumps = 1
const JumpPadHeight = 100.0
const JumpPadVelocity = -sqrt(2.0 * Gravity * JumpPadHeight)

var moveSpeed = 150
var moveDirection = 0
var jump = 0
var facing = -1
var IsAttacking = false

#Health Variables
@export var MaxHealth: int = 100
var Health = 100
var IsDead = false
var SpawnPosition = Vector2.ZERO

#Jump Tuning Variables
@export_group("Jump Tuning")
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var jump_cut_multiplier: float = 0.5

var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0

#Hit Reaction & Feedback Variables
@export_group("Hit Reaction & Feedback")
@export var hit_stun_duration: float = 0.25
@export var invincibility_duration: float = 0.5
@export var knockback_force: float = 160.0
@export var blink_duration: float = 0.3
@export var hit_camera_shake_strength: float = 6.0
@export var hit_camera_shake_duration: float = 0.2
@export var death_delay: float = 0.6
@export var void_death_delay: float = 0.3
@export var restart_fade_time: float = 0.25

@export_group("Death Physics & Landing")
## Deceleration applied to horizontal velocity while dead.
@export var death_friction: float = 400.0
## Maximum downward vertical velocity (terminal velocity) while falling.
@export var max_fall_speed: float = 450.0
## Maximum seconds to wait for death animation and landing before forcing level restart.
@export var max_death_wait: float = 1.5

var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0
var _death_anim_finished: bool = false
var _death_landed: bool = false
var _death_wait_timer: float = 0.0
var _is_void_death: bool = false
var is_invincible: bool = false
var invincibility_timer: float = 0.0

#Dodge Configuration
@export_group("Dodge Configuration")
@export var dodge_speed: float = 240.0
@export var dodge_duration: float = 0.67 # derived from 12 frames at 18 FPS
@export var dodge_cooldown: float = 0.6
@export var dodge_invincible: bool = true
@export var dodge_iframe_start: float = 0.05
@export var dodge_iframe_end: float = 0.50

var dodge_timer: float = 0.0
var dodge_cooldown_timer: float = 0.0
var dodge_dir_x: float = 1.0
var is_dodging: bool = false
var is_dodge_invincible: bool = false

#Finite State Machine
@export_group("FSM Safety Caps")
## Maximum allowed duration in HIT state before forcing recovery.
@export var max_hit_time: float = 0.6
## Maximum allowed duration in ATTACK state before forcing recovery.
@export var max_attack_time: float = 1.0
## Maximum allowed duration in DODGE state before forcing recovery.
@export var max_dodge_time: float = 1.0
## Maximum allowed duration in GRAPPLE state before forcing release.
@export var max_grapple_time: float = 8.0

var _state_timer: float = 0.0

@export_group("Debug")
## If true, prints player state transitions to output.
@export var debug_state: bool = false

var current_state: State = State.IDLE
var previous_state: State = State.IDLE

#Input Variables
var KeyUp = false
var KeyUpPressed = false
var KeyUpReleased = false
var KeyDown = false
var KeyLeft = false
var KeyRight = false
var KeyAttack = false
#endregion


func _ready():
	add_to_group("player")
	Health = MaxHealth
	SpawnPosition = global_position
	
	# Floor snap and platform settings to ensure smooth riding on moving platforms
	floor_snap_length = 14.0
	platform_on_leave = PlatformOnLeave.PLATFORM_ON_LEAVE_ADD_VELOCITY
	
	# Animation finished signal
	Sprite.animation_finished.connect(on_animation_finished)
	
	# Disable attack hitbox at the beginning
	hit_box.set_active(false)
	
	_setup_debug_ui()


func _physics_process(delta: float) -> void:
	# Process falling, landing, and deceleration while dead
	if IsDead or current_state == State.DEAD:
		_process_dead(delta)
		return
	
	# Process timers
	if invincibility_timer > 0.0:
		invincibility_timer -= delta
		if invincibility_timer <= 0.0:
			is_invincible = false
	
	if hit_stun_timer > 0.0:
		hit_stun_timer -= delta
		if hit_stun_timer <= 0.0:
			is_hit_stunned = false
	
	if dodge_cooldown_timer > 0.0:
		dodge_cooldown_timer -= delta
	
	_state_timer += delta
	_check_safety_caps()
	
	# Stunned state ignores inputs and handles knockback deceleration
	if is_hit_stunned or current_state == State.HIT:
		KeyUp = false
		KeyUpPressed = false
		KeyUpReleased = false
		KeyDown = false
		KeyLeft = false
		KeyRight = false
		KeyAttack = false
		moveDirection = 0
		
		# Decelerate horizontal velocity smoothly from knockback
		velocity.x = move_toward(velocity.x, 0.0, Acceleration * 1.5)
		HandleGravity(delta)
		if hit_box:
			hit_box.set_active(false)
		move_and_slide()
		
		if _debug_label:
			_debug_label.text = "%s\nstun:%.2f" % [get_state_name(current_state), hit_stun_timer]
		
		if hit_stun_timer <= 0.0:
			is_hit_stunned = false
			_recover_to_locomotion()
		return
	
	if _debug_label:
		_debug_label.text = "%s" % [get_state_name(current_state)]
	
	# Update coyote timer
	if is_on_floor():
		coyote_timer = coyote_time
		jump = 0
	else:
		coyote_timer -= delta
	
	# Input State
	GetInputStates()
	
	# Update jump buffer timer
	if KeyUpPressed:
		jump_buffer_timer = jump_buffer_time
	elif jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta
	
	# Grapple Mechanic
	HandleGrapple(delta)
	
	# Check Dodge Trigger: grounded, cooldown ready, valid state
	if Input.is_action_just_pressed("KeyDown") and is_on_floor() and dodge_cooldown_timer <= 0.0 and current_state not in [State.HIT, State.DEAD, State.GRAPPLE, State.ATTACK, State.DODGE]:
		change_state(State.DODGE)
		return
	
	# Check Interaction trigger: only when alive, not in Hit, Dead or Dodge
	if Input.is_action_just_pressed("KeyInteract") and not IsDead and current_state not in [State.HIT, State.DEAD, State.DODGE]:
		_try_interact()
	
	# Process Active State
	_update_state(current_state, delta)


# ============================================================
# FINITE STATE MACHINE (FSM)
# ============================================================

var _is_changing_state: bool = false

var _debug_label: Label = null

func _setup_debug_ui() -> void:
	if not debug_state:
		return
	_debug_label = Label.new()
	_debug_label.name = "FSMDebugLabel"
	_debug_label.add_theme_font_size_override("font_size", 8)
	_debug_label.add_theme_color_override("font_color", Color.YELLOW)
	_debug_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_debug_label.add_theme_constant_override("outline_size", 2)
	_debug_label.position = Vector2(-24, -36)
	add_child(_debug_label)

func change_state(new_state: State, reason: String = "") -> void:
	if _is_changing_state:
		return
	if new_state == current_state:
		return
	
	# Terminal state guard
	if current_state == State.DEAD:
		return
	
	# HIT cannot be interrupted while actively stunned, except by DEAD
	if current_state == State.HIT and is_hit_stunned and hit_stun_timer > 0.0 and new_state != State.DEAD:
		if debug_state:
			print("[Player FSM BLOCKED] Cannot interrupt active HIT stun to %s (reason: %s)" % [get_state_name(new_state), reason])
		return
	
	# DODGE cannot be interrupted except by DEAD, IDLE, RUN, FALL, or HIT (outside i-frames)
	if current_state == State.DODGE and new_state not in [State.DEAD, State.IDLE, State.RUN, State.FALL, State.HIT]:
		return
	
	_is_changing_state = true
	var old_state = current_state
	_exit_state(old_state)
	
	previous_state = old_state
	current_state = new_state
	_state_timer = 0.0
	
	_enter_state(current_state)
	_is_changing_state = false
	
	if debug_state:
		var timestamp = Time.get_ticks_msec() / 1000.0
		var r_str = (" (" + reason + ")") if reason != "" else ""
		print("[Player FSM %.3fs] %s -> %s%s" % [timestamp, get_state_name(old_state), get_state_name(current_state), r_str])


## Single consistent entry point deciding next locomotion state after Hit, Attack, Dodge, or Grapple.
func _recover_to_locomotion() -> void:
	if is_on_floor():
		change_state(State.RUN if moveDirection != 0 else State.IDLE, "recover_ground")
	else:
		change_state(State.FALL, "recover_air")


func _check_safety_caps() -> void:
	match current_state:
		State.HIT:
			if _state_timer > max_hit_time:
				push_warning("[Player FSM Safety] Hit state exceeded max duration (%.2fs). Forcing recovery." % max_hit_time)
				is_hit_stunned = false
				hit_stun_timer = 0.0
				_recover_to_locomotion()
		State.ATTACK:
			if _state_timer > max_attack_time:
				push_warning("[Player FSM Safety] Attack state exceeded max duration (%.2fs). Forcing recovery." % max_attack_time)
				IsAttacking = false
				if hit_box:
					hit_box.set_active(false)
				_recover_to_locomotion()
		State.DODGE:
			if _state_timer > max_dodge_time:
				push_warning("[Player FSM Safety] Dodge state exceeded max duration (%.2fs). Forcing recovery." % max_dodge_time)
				_exit_dodge()
				_recover_to_locomotion()
		State.GRAPPLE:
			if _state_timer > max_grapple_time:
				push_warning("[Player FSM Safety] Grapple state exceeded max duration (%.2fs). Forcing release." % max_grapple_time)
				release_grapple()


func get_state_name(s: State) -> String:
	match s:
		State.IDLE: return "Idle"
		State.RUN: return "Run"
		State.JUMP: return "Jump"
		State.FALL: return "Fall"
		State.ATTACK: return "Attack"
		State.HIT: return "Hit"
		State.DODGE: return "Dodge"
		State.GRAPPLE: return "Grapple"
		State.DEAD: return "Dead"
		_: return "Unknown"


func _enter_state(s: State) -> void:
	match s:
		State.IDLE:
			if Sprite and Sprite.sprite_frames.has_animation("Idle"):
				Sprite.play("Idle")
		State.RUN:
			if Sprite and Sprite.sprite_frames.has_animation("Run"):
				Sprite.play("Run")
		State.JUMP:
			if Sprite and Sprite.sprite_frames.has_animation("Jump"):
				Sprite.play("Jump")
		State.FALL:
			if Sprite and Sprite.sprite_frames.has_animation("Fall"):
				Sprite.play("Fall")
		State.ATTACK:
			IsAttacking = true
			if randi() % 2 == 0:
				if Sprite.sprite_frames.has_animation("Attack1"):
					Sprite.play("Attack1")
			else:
				if Sprite.sprite_frames.has_animation("Attack2"):
					Sprite.play("Attack2")
				elif Sprite.sprite_frames.has_animation("Attack1"):
					Sprite.play("Attack1")
		State.HIT:
			is_hit_stunned = true
			hit_stun_timer = hit_stun_duration
			is_invincible = true
			invincibility_timer = invincibility_duration
			if hit_box:
				hit_box.set_active(false)
			if Sprite:
				if Sprite.sprite_frames.has_animation("Hit"):
					Sprite.play("Hit")
				elif Sprite.sprite_frames.has_animation("hit"):
					Sprite.play("hit")
		State.DODGE:
			_enter_dodge()
		State.GRAPPLE:
			is_grappling = true
			if Sprite:
				if Sprite.sprite_frames.has_animation("Grapple"):
					Sprite.play("Grapple")
				elif Sprite.sprite_frames.has_animation("grapple"):
					Sprite.play("grapple")
		State.DEAD:
			IsDead = true
			if hit_box:
				hit_box.set_active(false)
			if hurt_box:
				hurt_box.set_active(false)
			if Sprite and Sprite.sprite_frames.has_animation("Death"):
				Sprite.play("Death")


func _exit_state(s: State) -> void:
	match s:
		State.ATTACK:
			IsAttacking = false
			if hit_box:
				hit_box.set_active(false)
		State.HIT:
			is_hit_stunned = false
			hit_stun_timer = 0.0
		State.DODGE:
			_exit_dodge()
		State.GRAPPLE:
			is_grappling = false
			if grapple_control and grapple_control.has_method("retract"):
				grapple_control.retract()


func _update_state(s: State, delta: float) -> void:
	match s:
		State.DODGE:
			_update_dodge(delta)
		
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, Acceleration)
			HandleGravity(delta)
			hitbox_control()
			move_and_slide()
		
		State.GRAPPLE:
			HandleGravity(delta)
			HandleJump()
			move_and_slide()
		
		State.IDLE, State.RUN, State.JUMP, State.FALL:
			HorizontalMovements()
			HandleGravity(delta)
			HandleJump()
			move_and_slide()
			
			# Attack input trigger
			if KeyAttack and not IsAttacking and not is_grappling:
				change_state(State.ATTACK)
				return
			
			# Natural state transitions
			if is_on_floor():
				if velocity.x != 0:
					change_state(State.RUN)
				else:
					change_state(State.IDLE)
			else:
				if velocity.y < 0:
					change_state(State.JUMP)
				else:
					change_state(State.FALL)


# ============================================================
# DODGE MECHANIC
# ============================================================

func _enter_dodge() -> void:
	is_dodging = true
	dodge_timer = dodge_duration
	is_dodge_invincible = false
	
	# Determine dodge direction: held input takes precedence, otherwise current facing
	if KeyLeft:
		dodge_dir_x = -1.0
		facing = 1 # face left
	elif KeyRight:
		dodge_dir_x = 1.0
		facing = -1 # face right
	else:
		dodge_dir_x = -1.0 if facing == 1 else 1.0
	
	if Sprite:
		Sprite.flip_h = (facing > 0)
		if Sprite.sprite_frames.has_animation("Dodge"):
			Sprite.play("Dodge")


func _update_dodge(delta: float) -> void:
	dodge_timer -= delta
	var elapsed = dodge_duration - dodge_timer
	
	# Update i-frame status
	if dodge_invincible and elapsed >= dodge_iframe_start and elapsed <= dodge_iframe_end:
		is_dodge_invincible = true
	else:
		is_dodge_invincible = false
	
	# Apply dodge velocity and gravity
	velocity.x = dodge_dir_x * dodge_speed
	HandleGravity(delta)
	move_and_slide()
	
	# Check dodge completion
	if dodge_timer <= 0.0:
		_recover_to_locomotion()


func _exit_dodge() -> void:
	is_dodging = false
	is_dodge_invincible = false
	dodge_timer = 0.0
	dodge_cooldown_timer = dodge_cooldown


# ============================================================
# GRAPPLE / MOVEMENT / INPUT
# ============================================================

func HandleGrapple(delta: float) -> void:
	if not grapple_control:
		return
	
	if Input.is_action_just_pressed("Grapple"):
		if not is_grappling:
			var success = grapple_control.launch()
			if success:
				change_state(State.GRAPPLE)
		else:
			release_grapple()
			return
	
	if Input.is_action_just_released("Grapple"):
		if is_grappling:
			release_grapple()
			return
	
	if is_grappling:
		grapple_control.handle_grapple(delta)


var _is_releasing_grapple: bool = false

func release_grapple() -> void:
	if _is_releasing_grapple:
		return
	_is_releasing_grapple = true
	is_grappling = false
	if grapple_control and grapple_control.has_method("retract"):
		grapple_control.retract()
	if current_state == State.GRAPPLE:
		_recover_to_locomotion()
	_is_releasing_grapple = false


func HorizontalMovements():
	moveDirection = Input.get_axis("KeyLeft", "KeyRight")
	if is_grappling or is_dodging:
		return
	velocity.x = move_toward(velocity.x, moveDirection * moveSpeed, Acceleration)


func GetInputStates():
	KeyUp = Input.is_action_pressed("KeyUp")
	KeyUpPressed = Input.is_action_just_pressed("KeyUp")
	KeyUpReleased = Input.is_action_just_released("KeyUp")
	KeyDown = Input.is_action_pressed("KeyDown")
	KeyLeft = Input.is_action_pressed("KeyLeft")
	KeyRight = Input.is_action_pressed("KeyRight")
	KeyAttack = Input.is_action_just_pressed("KeyAttack")
	
	if (KeyLeft):
		facing = 1
	if (KeyRight):
		facing = -1
	
	if Sprite and not is_dodging:
		Sprite.flip_h = (facing > 0)


func HandleAnimation():
	# Animation is managed by the FSM state changes
	pass


func HandleGravity(delta: float):
	if is_grappling:
		velocity.y += Gravity * delta
	elif (!is_on_floor()):
		velocity.y += Gravity * delta
	else:
		jump = 0


func HandleJump():
	# Process buffered or direct jump input
	if jump_buffer_timer > 0.0:
		if is_grappling:
			jump_buffer_timer = 0.0
			release_grapple()
			velocity.y = minf(velocity.y, JumpVelocity)
			jump = 1
			change_state(State.JUMP)
			return
		
		# Can jump if grounded, within coyote window, or mid-air jump available
		if is_on_floor() or coyote_timer > 0.0 or jump < MaxJumps:
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			velocity.y = JumpVelocity
			jump += 1
			change_state(State.JUMP)
	
	# Variable jump height: cut jump short on early release
	if KeyUpReleased and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func hitbox_control():
	if not Sprite:
		return
	
	var attack1Animation = Sprite.animation == "Attack1"
	var attack2Animation = Sprite.animation == "Attack2"
	var frame = Sprite.frame
	
	if hit_box_collision:
		if facing == 1:
			hit_box_collision.position.x = -abs(hit_box_collision.position.x)
		else:
			hit_box_collision.position.x = abs(hit_box_collision.position.x)
	
	if attack1Animation:
		if frame == 1:
			hit_box.set_active(true)
		elif frame == 3:
			hit_box.set_active(false)
	
	elif attack2Animation:
		if frame == 1:
			hit_box.set_active(true)
		elif frame == 4:
			hit_box.set_active(false)
	
	else:
		hit_box.set_active(false)


# ============================================================
# HEALTH / DAMAGE / DEATH
# ============================================================

func take_damage(damage: int, hit_position: Vector2 = Vector2.INF, hit_direction: Vector2 = Vector2.ZERO):
	if IsDead or is_invincible or is_dodge_invincible or current_state == State.DEAD:
		return
	
	var hit_pos = hit_position if hit_position != Vector2.INF else global_position
	var hit_dir = hit_direction
	if hit_dir == Vector2.ZERO:
		hit_dir = Vector2(facing, -0.3).normalized()
	
	# Interrupt grapple if hit mid-grapple
	if is_grappling:
		release_grapple()
	
	# Interrupt attack if hit mid-swing
	IsAttacking = false
	if hit_box:
		hit_box.set_active(false)
	
	# Interrupt dodge if hit outside i-frames
	if is_dodging:
		_exit_dodge()
	
	Health -= damage
	print("Player Health: ", Health)
	health_changed.emit(Health, MaxHealth)
	
	# Blood particle splatter
	CombatEffects.spawn_blood(get_tree(), hit_pos, hit_dir, damage)
	
	# Sprite white flash / blink
	CombatEffects.blink_sprite(Sprite, blink_duration)
	
	# Camera shake (player only)
	if camera and camera.has_method("shake"):
		camera.shake(hit_camera_shake_strength, hit_camera_shake_duration)
	
	damaged.emit(damage, hit_pos, hit_dir)
	
	if Health <= 0:
		Health = 0
		health_changed.emit(Health, MaxHealth)
		die()
		return
	
	# Knockback impulse away from damage source
	var kb_x = hit_dir.x
	if absf(kb_x) < 0.1:
		kb_x = float(facing)
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-120.0, hit_dir.y * knockback_force))
	
	change_state(State.HIT)


## Restores player health up to MaxHealth and emits health_changed.
func heal(amount: int) -> void:
	if IsDead or current_state == State.DEAD:
		return
	Health = mini(MaxHealth, Health + amount)
	print("Player Healed by ", amount, " -> Health: ", Health, " / ", MaxHealth)
	health_changed.emit(Health, MaxHealth)


## Directly applies non-lethal bleed health reduction without hit reaction, camera shake, or invincibility.
func apply_bleed(amount: int, floor_hp: int = 1) -> void:
	if IsDead or current_state == State.DEAD:
		return
	if Health <= floor_hp:
		return
	Health = maxi(floor_hp, Health - amount)
	health_changed.emit(Health, MaxHealth)


func die(is_void: bool = false):
	if IsDead or current_state == State.DEAD:
		return
	
	release_grapple()
	_exit_dodge()
	
	IsDead = true
	IsAttacking = false
	is_hit_stunned = false
	hit_stun_timer = 0.0
	is_invincible = true
	invincibility_timer = 999.0
	_is_void_death = is_void
	_death_anim_finished = false
	_death_landed = is_on_floor()
	_death_wait_timer = 0.0
	
	# Disable attack hitbox & hurtbox so player cannot damage or be damaged while dead
	if hit_box:
		hit_box.set_active(false)
	if hurt_box:
		hurt_box.set_active(false)
	
	# Ignore collisions with enemies so corpse neither pushes nor gets pushed by enemies
	var tree = get_tree() if is_inside_tree() else Engine.get_main_loop() as SceneTree
	if tree != null:
		var enemies = tree.get_nodes_in_group("enemy")
		for e in enemies:
			if e is CollisionObject2D and is_instance_valid(e):
				add_collision_exception_with(e)
	
	# Reset shader flash if any
	if Sprite and Sprite.material is ShaderMaterial:
		(Sprite.material as ShaderMaterial).set_shader_parameter("flash_modifier", 0.0)
	
	change_state(State.DEAD)
	died.emit(is_void)
	
	# Clean up any active heal orbs in flight
	if tree != null:
		tree.call_group("heal_orbs", "queue_free")
	
	if is_void:
		velocity = Vector2.ZERO
		if tree != null:
			tree.create_timer(void_death_delay).timeout.connect(_on_death_delay_timeout)
	else:
		if Sprite and Sprite.sprite_frames.has_animation("Death"):
			Sprite.play("Death")
		else:
			_death_anim_finished = true


func _process_dead(delta: float) -> void:
	if _is_void_death:
		return
	
	_death_wait_timer += delta
	
	# Horizontal velocity decays to 0 with death_friction
	velocity.x = move_toward(velocity.x, 0.0, death_friction * delta)
	
	# Apply gravity and cap at max_fall_speed
	if not is_on_floor():
		velocity.y = minf(velocity.y + Gravity * delta, max_fall_speed)
	else:
		_death_landed = true
	
	# Floor snapping stays active to properly ride moving platforms
	floor_snap_length = 14.0
	move_and_slide()
	
	if is_on_floor():
		_death_landed = true
	
	# Restart when both animation finished and landed, or if max wait timeout reached
	if (_death_anim_finished and _death_landed) or (_death_wait_timer >= max_death_wait):
		restart_level()


## Called when entering a void / KillZone area. Bypasses invincibility and prompts death flow.
func take_void_damage() -> void:
	if IsDead or current_state == State.DEAD:
		return
	die(true)


## Instantly kills the player (e.g. when landing on a lethal enemy). Bypasses invincibility and health.
func die_instantly() -> void:
	if IsDead or current_state == State.DEAD:
		return
	die(false)


## If true, restart_level() records death and sets _is_restarting without reloading the scene tree.
@export var disable_auto_restart: bool = false
var _is_restarting: bool = false


## Resets the player instance to alive/idle state without reloading the scene tree.
func reset_after_death() -> void:
	IsDead = false
	is_invincible = false
	invincibility_timer = 0.0
	_is_restarting = false
	_death_anim_finished = false
	_death_landed = false
	_death_wait_timer = 0.0
	_is_void_death = false
	is_grappling = false
	is_dodging = false
	is_dodge_invincible = false
	is_hit_stunned = false
	hit_stun_timer = 0.0
	dodge_timer = 0.0
	Health = MaxHealth
	health_changed.emit(Health, MaxHealth)
	if hurt_box:
		hurt_box.set_active(true)
	if hit_box:
		hit_box.set_active(false)
	current_state = State.IDLE
	previous_state = State.IDLE
	_enter_state(State.IDLE)
	if Sprite:
		Sprite.play("Idle")
	var bd = get_node_or_null("BleedDrain")
	if bd and bd.has_method("reset_bleed"):
		bd.reset_bleed()


## Reloads the current scene, optionally performing a short fade to black.
func restart_level() -> void:
	if _is_restarting:
		return
	_is_restarting = true
	
	GameState.record_death()
	
	# Ensure normal engine time scale and unpaused state
	Engine.time_scale = 1.0
	get_tree().paused = false
	
	if disable_auto_restart:
		return
	
	if restart_fade_time > 0.0 and is_inside_tree() and get_tree().current_scene != null:
		var canvas = CanvasLayer.new()
		canvas.layer = 100
		var rect = ColorRect.new()
		rect.color = Color(0, 0, 0, 0)
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		canvas.add_child(rect)
		get_tree().current_scene.add_child(canvas)
		
		var tween = create_tween()
		if tween != null:
			tween.tween_property(rect, "color:a", 1.0, restart_fade_time)
			tween.finished.connect(func():
				get_tree().call_deferred("reload_current_scene")
			)
			return
	
	get_tree().call_deferred("reload_current_scene")


func on_animation_finished():
	if Sprite.animation == "Attack1" or Sprite.animation == "Attack2":
		IsAttacking = false
		if hit_box:
			hit_box.set_active(false)
		if current_state == State.ATTACK:
			_recover_to_locomotion()
	
	elif Sprite.animation == "Dodge":
		if current_state == State.DODGE:
			_recover_to_locomotion()
	
	elif Sprite.animation == "Death":
		_death_anim_finished = true
		if _death_landed or _death_wait_timer >= max_death_wait:
			restart_level()


func _on_death_delay_timeout() -> void:
	restart_level()


# ============================================================
# INTERACTION
# ============================================================

## Interacts with the closest Interactable in range when KeyInteract (L) is pressed.
func _try_interact() -> void:
	if not interaction_area:
		return
	var overlapping = interaction_area.get_overlapping_areas()
	var closest_interactable: Area2D = null
	var min_dist: float = INF
	
	for area in overlapping:
		if area.is_in_group("interactable") and area.has_method("interact"):
			var dist = global_position.distance_squared_to(area.global_position)
			if dist < min_dist:
				min_dist = dist
				closest_interactable = area
	
	if closest_interactable != null:
		closest_interactable.interact(self)
