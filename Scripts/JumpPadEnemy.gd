extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(heal_amount: int, death_position: Vector2)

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
@export_group("Combat & Healing")
@export var MaxHealth: int = 30
@export var heal_amount: int = 10
@export var orb_count: int = 5
@export var custom_heal_per_orb: int = 0
var Health = MaxHealth
var IsDead = false

# Hit Reaction & Feedback Variables
@export_group("Hit Reaction & Feedback")
@export var hit_stun_duration: float = 0.25
@export var knockback_force: float = 140.0
@export var blink_duration: float = 0.3

@export_group("Jump Pad / Stomp Behavior")
## If true, stomping or landing on this enemy from above kills the player instantly.
## If false, restores the old jump-pad bounce.
@export var stomp_kills_player: bool = true

@onready var stomp_detector: Area2D = get_node_or_null("StompDetector")

var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0


func _ready():
	add_to_group("enemy")
	if get_parent():
		get_parent().add_to_group("enemy")

	# Enemy HitBox starts disabled
	hit_box.set_active(false)

	# Detect when animations finish
	enemysprite.animation_finished.connect(_on_animation_finished)


func _physics_process(delta):
	# Stop all logic after death
	if IsDead:
		return

	# If stunned by hit, pause chase/attack and recover
	if is_hit_stunned:
		hit_stun_timer -= delta
		if hit_stun_timer <= 0.0:
			is_hit_stunned = false
		
		_enemy_Gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		hit_box.set_active(false)
		move_and_slide()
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

func take_damage(damage: int, hit_position: Vector2 = Vector2.INF, hit_direction: Vector2 = Vector2.ZERO):
	if IsDead:
		return

	var hit_pos = hit_position if hit_position != Vector2.INF else global_position
	var hit_dir = hit_direction
	if hit_dir == Vector2.ZERO:
		if player != null:
			hit_dir = (global_position - player.global_position).normalized()
		else:
			hit_dir = Vector2.RIGHT

	print("Enemy hit for ", damage, " damage")

	Health -= damage

	print("Enemy Health: ", Health, "/", MaxHealth)

	# Centralized blood particle splatter and sprite flash
	CombatEffects.spawn_blood(get_tree(), hit_pos, hit_dir, damage)
	CombatEffects.blink_sprite(enemysprite, blink_duration)

	damaged.emit(damage, hit_pos, hit_dir)

	if Health <= 0:
		Health = 0
		die()
		return

	# Physical stagger (knockback + brief stun interrupting current behavior)
	is_hit_stunned = true
	hit_stun_timer = hit_stun_duration
	hit_box.set_active(false)

	var kb_x = hit_dir.x
	if absf(kb_x) < 0.1:
		kb_x = 1.0 if (player != null and player.global_position.x < global_position.x) else -1.0
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-80.0, hit_dir.y * knockback_force))


# ============================================================
# DEATH
# ============================================================

func die():
	if IsDead:
		return

	IsDead = true
	is_hit_stunned = false
	hit_stun_timer = 0.0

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

	# Disable StompDetector
	if stomp_detector:
		stomp_detector.set_deferred("monitoring", false)
		stomp_detector.set_deferred("monitorable", false)

	# Emit died signal and spawn heal orbs flying toward player
	died.emit(heal_amount, global_position)
	CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count, custom_heal_per_orb)

	# Play Death animation
	enemysprite.play("Death")


# ============================================================
# STOMP DETECTION
# ============================================================

func _on_stomp_detector_body_entered(body: Node2D) -> void:
	if IsDead:
		return
	if body == null or not is_instance_valid(body):
		return
	if not body.is_in_group("player"):
		return
	
	var p = body as CharacterBody2D
	if p == null:
		return
	if p.get("IsDead") == true:
		return
	
	# Only falling / downward velocity counts as landing from above
	if p.velocity.y < 0.0:
		return
	
	# Verify player's position is above the enemy center region
	if p.global_position.y > global_position.y:
		return
	
	if stomp_kills_player:
		if p.has_method("die_instantly"):
			p.die_instantly()
		elif p.has_method("die"):
			p.die()
	else:
		# Old jump pad bounce behavior
		if "JumpPadVelocity" in p:
			p.velocity.y = p.JumpPadVelocity
		else:
			p.velocity.y = JumpPadVelocity


# ============================================================
# ANIMATION FINISHED
# ============================================================

func _on_animation_finished():
	if enemysprite.animation == "Death":
		print("Death animation finished")

		# Remove enemy from scene
		queue_free()
