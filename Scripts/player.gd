extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(is_void: bool)
signal health_changed(current_health: int, max_health: int)

#region Player Variables
#Nodes
@onready var Sprite = $AnimatedSprite2D
@onready var Collision = $CollisionShape2D
@onready var hit_box = $HitBox
@onready var hit_box_collision = $HitBox/CollisionShape2D
@onready var hurt_box = $HurtBox
@onready var grapple_control = get_node_or_null("GrappleControl")
@onready var camera = get_node_or_null("Camera2D")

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

var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0
var is_invincible: bool = false
var invincibility_timer: float = 0.0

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
	# Save player's starting position
	SpawnPosition = global_position
	
	# Floor snap and platform settings to ensure smooth riding on moving platforms
	floor_snap_length = 14.0
	platform_on_leave = PlatformOnLeave.PLATFORM_ON_LEAVE_ADD_VELOCITY
	
	# Animation finished signal
	Sprite.animation_finished.connect(on_animation_finished)
	
	# Disable attack hitbox at the beginning
	hit_box.set_active(false)


func _physics_process(delta: float) -> void:
	# Stop all player control while dead
	if IsDead:
		return
	
	# Process hit stun & invincibility timers
	if invincibility_timer > 0.0:
		invincibility_timer -= delta
		if invincibility_timer <= 0.0:
			is_invincible = false
	
	if hit_stun_timer > 0.0:
		hit_stun_timer -= delta
		if hit_stun_timer <= 0.0:
			is_hit_stunned = false
	
	# Stunned state ignores inputs and handles knockback deceleration
	if is_hit_stunned:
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
		HandleAnimation()
		if hit_box:
			hit_box.set_active(false)
		move_and_slide()
		return
	
	# Update coyote timer
	if is_on_floor():
		coyote_timer = coyote_time
		jump = 0
	else:
		coyote_timer -= delta
	
	#Input State
	GetInputStates()
	
	# Update jump buffer timer
	if KeyUpPressed:
		jump_buffer_timer = jump_buffer_time
	elif jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta
	
	#Grapple Mechanic
	HandleGrapple(delta)
	
	#Movement
	HorizontalMovements()
	HandleGravity(delta)
	HandleJump()
	
	#Animations
	HandleAnimation()
	
	#HitboxControl
	hitbox_control()
	
	#Commit Movement
	move_and_slide()


func HandleGrapple(delta: float) -> void:
	if not grapple_control:
		return
	
	if Input.is_action_just_pressed("Grapple"):
		if not is_grappling:
			if grapple_control.launch():
				is_grappling = true
		else:
			release_grapple()
			return
	
	if Input.is_action_just_released("Grapple"):
		if is_grappling:
			release_grapple()
			return
	
	if is_grappling:
		grapple_control.handle_grapple(delta)


func release_grapple() -> void:
	is_grappling = false
	if grapple_control and grapple_control.has_method("retract"):
		grapple_control.retract()


func HorizontalMovements():
	moveDirection = Input.get_axis("KeyLeft", "KeyRight")
	if is_grappling:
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


func HandleAnimation():
	if not Sprite:
		return
	
	Sprite.flip_h = (facing > 0)
	
	# Keep playing Hit animation while stunned
	if is_hit_stunned:
		if Sprite.sprite_frames.has_animation("Hit"):
			Sprite.play("Hit")
		elif Sprite.sprite_frames.has_animation("hit"):
			Sprite.play("hit")
		return
	
	# Start attack
	if (KeyAttack && !IsAttacking):
		if is_grappling:
			return
		IsAttacking = true
		
		if (randi() % 2 == 0):
			Sprite.play("Attack1")
		else:
			Sprite.play("Attack2")
		
		return
	
	# Keep attack animation from being interrupted
	if (IsAttacking):
		return
	
	# Grapple animation
	if is_grappling:
		if Sprite.sprite_frames.has_animation("Grapple"):
			Sprite.play("Grapple")
		elif Sprite.sprite_frames.has_animation("grapple"):
			Sprite.play("grapple")
		return
	
	# Normal animations
	if (is_on_floor()):
		if (velocity.x != 0):
			Sprite.play("Run")
		else:
			Sprite.play("Idle")
	else:
		if (velocity.y < 0):
			Sprite.play("Jump")
		else:
			Sprite.play("Fall")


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
			return
		
		# Can jump if grounded, within coyote window, or mid-air jump available
		if is_on_floor() or coyote_timer > 0.0 or jump < MaxJumps:
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			velocity.y = JumpVelocity
			jump += 1
	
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


#region Health / Damage / Death

func take_damage(damage: int, hit_position: Vector2 = Vector2.INF, hit_direction: Vector2 = Vector2.ZERO):
	if IsDead or is_invincible:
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
	
	# Stun & Invincibility window
	is_hit_stunned = true
	hit_stun_timer = hit_stun_duration
	is_invincible = true
	invincibility_timer = invincibility_duration
	
	# Knockback impulse away from damage source
	var kb_x = hit_dir.x
	if absf(kb_x) < 0.1:
		kb_x = float(facing)
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-120.0, hit_dir.y * knockback_force))
	
	# Play Hit animation
	if Sprite.sprite_frames.has_animation("Hit"):
		Sprite.play("Hit")
	elif Sprite.sprite_frames.has_animation("hit"):
		Sprite.play("hit")


## Restores player health up to MaxHealth and emits health_changed.
func heal(amount: int) -> void:
	if IsDead:
		return
	Health = mini(MaxHealth, Health + amount)
	print("Player Healed by ", amount, " -> Health: ", Health, " / ", MaxHealth)
	health_changed.emit(Health, MaxHealth)


func die(is_void: bool = false):
	if IsDead:
		return
	
	release_grapple()
	IsDead = true
	IsAttacking = false
	is_hit_stunned = false
	hit_stun_timer = 0.0
	is_invincible = false
	invincibility_timer = 0.0
	
	# Stop movement
	velocity = Vector2.ZERO
	
	# Disable attack hitbox & hurtbox
	if hit_box:
		hit_box.set_active(false)
	if hurt_box:
		hurt_box.set_active(false)
	
	# Reset shader flash if any
	if Sprite and Sprite.material is ShaderMaterial:
		(Sprite.material as ShaderMaterial).set_shader_parameter("flash_modifier", 0.0)
	
	died.emit(is_void)
	
	# Clean up any active heal orbs in flight
	if is_inside_tree():
		get_tree().call_group("heal_orbs", "queue_free")
	
	if is_void:
		# Void death: short delay, no long death animation
		get_tree().create_timer(void_death_delay).timeout.connect(_on_death_delay_timeout)
	else:
		# Combat death: play death animation if available, otherwise timer
		if Sprite and Sprite.sprite_frames.has_animation("Death"):
			Sprite.play("Death")
		else:
			get_tree().create_timer(death_delay).timeout.connect(_on_death_delay_timeout)


## Called when entering a void / KillZone area. Bypasses invincibility and prompts death flow.
func take_void_damage() -> void:
	if IsDead:
		return
	die(true)


## Instantly kills the player (e.g. when landing on a lethal enemy). Bypasses invincibility and health.
func die_instantly() -> void:
	if IsDead:
		return
	die(false)


var _is_restarting: bool = false


## Reloads the current scene, optionally performing a short fade to black.
func restart_level() -> void:
	if _is_restarting:
		return
	_is_restarting = true
	
	# Ensure normal engine time scale and unpaused state
	Engine.time_scale = 1.0
	get_tree().paused = false
	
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

#endregion


func on_animation_finished():
	# Attack animation finished
	if Sprite.animation == "Attack1" or Sprite.animation == "Attack2":
		IsAttacking = false
	
	# Death animation finished
	elif Sprite.animation == "Death":
		restart_level()


func _on_death_delay_timeout() -> void:
	restart_level()
