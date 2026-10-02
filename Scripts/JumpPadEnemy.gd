extends CharacterBody2D

@onready var enemysprite = $AnimatedSprite2D
@onready var enemycollison = $CollisionShape2D
@onready var detectioncollison = $PlayerDetection/CollisionShape2D
@onready var player = get_node_or_null("../../../Player/Player")
@onready var hit_box = $HitBox
@onready var hurt_box = $HurtBox

var Gravity = 900
var chase = false

const Velocity = 75
const JumpVelocity = -200
var JumpPadHeight = 100.0
@onready var JumpPadVelocity = -sqrt(2.0 * Gravity * JumpPadHeight)

# Health
const MaxHealth = 30
var Health = MaxHealth
var IsDead = false


func _ready():
	# Enemy HitBox starts disabled
	hit_box.set_active(false)

	# Detect when animations finish
	enemysprite.animation_finished.connect(_on_animation_finished)


func _physics_process(delta):
	# Stop all logic after death
	if IsDead:
		return

	_enemy_Gravity(delta)
	EnemyChase()
	hitbox_control()

	move_and_slide()


# ============================================================
# GRAVITY
# ============================================================

func _enemy_Gravity(delta):
	if not is_on_floor():
		velocity.y += Gravity * delta


# ============================================================
# PLAYER DETECTION
# ============================================================

func _on_player_detection_body_entered(body: Node2D):
	if body.name == "Player":
		chase = true


func _on_player_detection_body_exited(body: Node2D):
	if body.name == "Player":
		chase = false


# ============================================================
# ENEMY CHASE
# ============================================================

func EnemyChase():
	if chase == true and player != null:
		if is_on_floor():
			if player.global_position.x > global_position.x:
				velocity.x = Velocity
				velocity.y = JumpVelocity
				enemysprite.play("Jump")

			elif player.global_position.x < global_position.x:
				velocity.x = -Velocity
				velocity.y = JumpVelocity
				enemysprite.play("Jump")
			else:
				velocity.x = 0
		else:
			enemysprite.play("Jump")

	else:
		velocity.x = 0
		if is_on_floor() and velocity.y >= 0:
			velocity.y = 0
			enemysprite.play("Idle")
		else:
			enemysprite.play("Jump")


# ============================================================
# ENEMY HITBOX
# ============================================================

func hitbox_control():
	if IsDead:
		hit_box.set_active(false)
		return

	# Enemy currently has no attack animation.
	# HitBox is active while chasing.
	if chase:
		hit_box.set_active(true)
	else:
		hit_box.set_active(false)


# ============================================================
# HEALTH / DAMAGE
# ============================================================

func take_damage(damage: int):
	if IsDead:
		return

	print("Enemy hit for ", damage, " damage")

	Health -= damage

	print("Enemy Health: ", Health, "/", MaxHealth)

	if Health <= 0:
		Health = 0
		die()


# ============================================================
# DEATH
# ============================================================

func die():
	if IsDead:
		return

	IsDead = true

	print("Enemy Died")

	# Stop movement
	velocity = Vector2.ZERO

	# Stop chasing
	chase = false

	# Disable enemy HitBox
	hit_box.set_active(false)

	# Disable enemy HurtBox
	if hurt_box:
		hurt_box.set_active(false)

	# Disable PlayerDetection
	detectioncollison.set_deferred("disabled", true)

	# Disable enemy collision
	enemycollison.set_deferred("disabled", true)

	# Play Death animation
	enemysprite.play("Death")


# ============================================================
# ANIMATION FINISHED
# ============================================================

func _on_animation_finished():
	if enemysprite.animation == "Death":
		print("Death animation finished")

		# Remove enemy from scene
		queue_free()
