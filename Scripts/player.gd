extends CharacterBody2D

#region Player Variables
#Nodes
@onready var Sprite = $AnimatedSprite2D
@onready var Collision = $CollisionShape2D
@onready var hit_box = $HitBox
@onready var hit_box_collision = $HitBox/CollisionShape2D
@onready var hurt_box = $HurtBox
@onready var grapple_control = get_node_or_null("GrappleControl")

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
var MaxHealth = 100
var Health = 100
var IsDead = false
var SpawnPosition = Vector2.ZERO

#Input Variables
var KeyUp = false
var KeyDown = false
var KeyLeft = false
var KeyRight = false
var KeyJump = false
var KeyJumpPressed = false
var KeyAttack = false
#endregion


func _ready():
	# Save player's starting position
	SpawnPosition = global_position
	
	# Animation finished signal
	Sprite.animation_finished.connect(on_animation_finished)
	
	# Disable attack hitbox at the beginning
	hit_box.set_active(false)


func _physics_process(delta: float) -> void:
	# Stop all player control while dead
	if IsDead:
		return
	
	#Input State
	GetInputStates()
	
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
		if moveDirection != 0:
			velocity.x += moveDirection * Acceleration * 1.5
		return
	velocity.x = move_toward(velocity.x, moveDirection * moveSpeed, Acceleration)


func GetInputStates():
	KeyUp = Input.is_action_pressed("KeyUp")
	KeyDown = Input.is_action_pressed("KeyDown")
	KeyLeft = Input.is_action_pressed("KeyLeft")
	KeyRight = Input.is_action_pressed("KeyRight")
	KeyJump = Input.is_action_pressed("KeyJump")
	KeyJumpPressed = Input.is_action_just_pressed("KeyJump")
	KeyAttack = Input.is_action_just_pressed("KeyAttack")
	
	if (KeyLeft):
		facing = 1
	
	if (KeyRight):
		facing = -1


func HandleAnimation():
	if not Sprite:
		return
	
	Sprite.flip_h = (facing > 0)
	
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
		velocity.y += Gravity * delta * 0.3
	elif (!is_on_floor()):
		velocity.y += Gravity * delta
	else:
		jump = 0


func HandleJump():
	if(KeyJumpPressed):
		if is_grappling:
			release_grapple()
			velocity.y = JumpVelocity
			jump = 1
			return
		if(jump < MaxJumps):
			velocity.y = JumpVelocity
			jump += 1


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

func take_damage(damage: int):
	if IsDead:
		return
	
	Health -= damage
	
	print("Player Health: ", Health)
	
	if Health <= 0:
		Health = 0
		die()


func die():
	if IsDead:
		return
	
	release_grapple()
	IsDead = true
	IsAttacking = false
	
	# Stop movement
	velocity = Vector2.ZERO
	
	# Disable attack hitbox
	if hit_box:
		hit_box.set_active(false)
	
	# Disable hurtbox
	if hurt_box:
		hurt_box.set_active(false)
	
	# Play death animation
	if Sprite:
		Sprite.play("Death")


func respawn():
	release_grapple()
	
	# Reset position
	global_position = SpawnPosition
	
	# Reset health
	Health = MaxHealth
	
	# Reset movement
	velocity = Vector2.ZERO
	
	# Reset jump
	jump = 0
	
	# Reset attack state
	IsAttacking = false
	
	# Reset death state
	IsDead = false
	
	# Disable attack hitbox
	if hit_box:
		hit_box.set_active(false)
	
	# Re-enable hurtbox
	if hurt_box:
		hurt_box.set_active(true)
	
	# Play idle animation
	if Sprite:
		Sprite.play("Idle")


#endregion


func on_animation_finished():
	# Attack animation finished
	if Sprite.animation == "Attack1" or Sprite.animation == "Attack2":
		IsAttacking = false
	
	# Death animation finished
	elif Sprite.animation == "Death":
		respawn()
