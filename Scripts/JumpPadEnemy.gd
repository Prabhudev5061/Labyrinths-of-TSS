class_name JumpPadEnemy
extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(heal_amount: int, death_position: Vector2)

enum State { IDLE, ATTACK, HIT, DEAD }

@onready var enemysprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var enemycollison: CollisionShape2D = $CollisionShape2D
@onready var detectioncollison: CollisionShape2D = $PlayerDetection/CollisionShape2D
@onready var hit_box: HitBox = $HitBox
@onready var hurt_box: HurtBox = $HurtBox
@onready var stomp_detector: Area2D = get_node_or_null("StompDetector")

# Physics & Movement
@export_group("Movement & Physics")
@export var bounce_speed: float = 75.0
@export var jump_velocity: float = -200.0
@export var gravity: float = 900.0
@export var jump_pad_height: float = 100.0

# Health & Combat
@export_group("Combat & Healing")
@export var MaxHealth: int = 30
@export var heal_amount: int = 10
@export var orb_count: int = 5
@export var custom_heal_per_orb: int = 0

@export_group("Balance Integration")
@export var use_balance_table: bool = true
@export var balance_resource: Resource = null

# Hit Reaction & Feedback
@export_group("Hit Reaction & Feedback")
@export var hit_stun_duration: float = 0.25
@export var knockback_force: float = 140.0
@export var blink_duration: float = 0.3

# Stomp Behavior
@export_group("Jump Pad / Stomp Behavior")
## If true, stomping or landing on this enemy from above kills the player instantly.
## If false, restores the old jump-pad bounce.
@export var stomp_kills_player: bool = true

# FSM Safety Caps
@export_group("FSM Safety Caps")
@export var max_hit_time: float = 0.6
@export var max_attack_time: float = 3.5

var _state_timer: float = 0.0

# State Machine & Runtime Variables
var current_state: State = State.IDLE
var Health: int = 30
var IsDead: bool = false
var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0
var chase: bool = false
var player: Node2D = null
var last_damage_source_team: int = -1
var last_damage_source: Node = null

# Calculated jump pad velocity for player bouncing
var JumpPadVelocity: float = -424.26


const EnemyBalanceScript = preload("res://Scripts/enemy_balance.gd")

func _ready() -> void:
	add_to_group("enemy")
	if get_parent():
		get_parent().add_to_group("enemy")
	
	if use_balance_table:
		var bal = balance_resource if balance_resource != null else EnemyBalanceScript.get_default_balance()
		if bal != null:
			var stats = bal.get_enemy_stats("jumppadenemy")
			MaxHealth = stats["max_health"]
			if hit_box:
				hit_box.damage = stats["attack_damage"]
			heal_amount = stats["heal_amount"]
			orb_count = stats["orb_count"]
	
	Health = MaxHealth
	JumpPadVelocity = -sqrt(2.0 * gravity * jump_pad_height)
	
	if hit_box:
		hit_box.set_active(false)
	
	if enemysprite:
		if not enemysprite.animation_finished.is_connected(_on_animation_finished):
			enemysprite.animation_finished.connect(_on_animation_finished)
	
	_find_player()
	change_state(State.IDLE)


func _physics_process(delta: float) -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	_apply_gravity(delta)
	
	_state_timer += delta
	_check_safety_caps()
	
	_find_player()
	_update_state(current_state, delta)
	move_and_slide()


func _check_safety_caps() -> void:
	match current_state:
		State.HIT:
			if _state_timer > max_hit_time:
				push_warning("[%s FSM Safety] Hit state exceeded max duration (%.2fs). Forcing recovery." % [name, max_hit_time])
				is_hit_stunned = false
				hit_stun_timer = 0.0
				change_state(State.ATTACK if (chase and player != null and is_instance_valid(player) and player.get("IsDead") != true) else State.IDLE)
		State.ATTACK:
			if _state_timer > max_attack_time:
				push_warning("[%s FSM Safety] Attack state exceeded max duration (%.2fs). Forcing recovery." % [name, max_attack_time])
				change_state(State.IDLE)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta


func _find_player() -> void:
	if player != null and is_instance_valid(player):
		return
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			var p = tree.get_first_node_in_group("player")
			if p and p is Node2D:
				player = p as Node2D
				return
	player = get_node_or_null("../../../Player/Player")


# ============================================================
# STATE MACHINE TRANSITIONS & UPDATE
# ============================================================

func change_state(new_state: State) -> void:
	if IsDead and new_state != State.DEAD:
		return
	if new_state == current_state:
		return
	
	# Exit current state
	match current_state:
		State.ATTACK:
			if hit_box:
				hit_box.set_active(false)
		State.HIT:
			is_hit_stunned = false
			hit_stun_timer = 0.0
	
	current_state = new_state
	_state_timer = 0.0
	
	# Enter new state
	match current_state:
		State.IDLE:
			velocity.x = 0.0
			if hit_box:
				hit_box.set_active(false)
			if enemysprite and is_on_floor():
				enemysprite.play("Idle")
		
		State.ATTACK:
			if hit_box:
				hit_box.set_active(true)
			if enemysprite:
				enemysprite.play("Jump")
		
		State.HIT:
			is_hit_stunned = true
			hit_stun_timer = hit_stun_duration
			if hit_box:
				hit_box.set_active(false)
		
		State.DEAD:
			IsDead = true
			is_hit_stunned = false
			velocity = Vector2.ZERO
			if hit_box:
				hit_box.set_active(false)
			if hurt_box:
				hurt_box.set_active(false)
			if enemycollison:
				enemycollison.set_deferred("disabled", true)
			if detectioncollison:
				detectioncollison.set_deferred("disabled", true)
			if stomp_detector:
				stomp_detector.set_deferred("monitoring", false)
				stomp_detector.set_deferred("monitorable", false)
			if enemysprite:
				enemysprite.play("Death")


func _update_state(state: State, delta: float) -> void:
	match state:
		State.IDLE:
			velocity.x = 0.0
			if is_on_floor():
				velocity.y = 0.0
				if enemysprite and enemysprite.animation != "Idle":
					enemysprite.play("Idle")
			else:
				if enemysprite and enemysprite.animation != "Jump":
					enemysprite.play("Jump")
			if chase:
				change_state(State.ATTACK)
		
		State.ATTACK:
			if not chase:
				if is_on_floor() and velocity.y >= 0.0:
					change_state(State.IDLE)
					return
			
			if is_on_floor():
				if player != null and is_instance_valid(player) and player.get("IsDead") != true:
					var p_x = player.global_position.x
					if p_x > global_position.x + 2.0:
						velocity.x = bounce_speed
						velocity.y = jump_velocity
						if enemysprite:
							enemysprite.play("Jump")
					elif p_x < global_position.x - 2.0:
						velocity.x = -bounce_speed
						velocity.y = jump_velocity
						if enemysprite:
							enemysprite.play("Jump")
					else:
						velocity.x = 0.0
						velocity.y = jump_velocity
						if enemysprite:
							enemysprite.play("Jump")
				else:
					velocity.x = 0.0
					if is_on_floor() and velocity.y >= 0.0:
						change_state(State.IDLE)
						return
			else:
				if enemysprite and enemysprite.animation != "Jump":
					enemysprite.play("Jump")
			
			if hit_box:
				hit_box.set_active(true)
		
		State.HIT:
			hit_stun_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
			if hit_box:
				hit_box.set_active(false)
			if hit_stun_timer <= 0.0:
				if chase and player != null and is_instance_valid(player) and player.get("IsDead") != true:
					change_state(State.ATTACK)
				else:
					change_state(State.IDLE)
		
		State.DEAD:
			pass


# ============================================================
# PLAYER DETECTION SIGNALS
# ============================================================

func _on_player_detection_body_entered(body: Node2D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body.is_in_group("player") or body.name == "Player":
		chase = true
		if player == null and body is Node2D:
			player = body
		if current_state == State.IDLE:
			change_state(State.ATTACK)


func _on_player_detection_body_exited(body: Node2D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body.is_in_group("player") or body.name == "Player":
		chase = false


# ============================================================
# HEALTH / DAMAGE / DEATH
# ============================================================

func take_damage(damage: int, hit_position: Vector2 = Vector2.INF, hit_direction: Vector2 = Vector2.ZERO) -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	var hit_pos = hit_position if hit_position != Vector2.INF else global_position
	var hit_dir = hit_direction
	if hit_dir == Vector2.ZERO:
		if player != null and is_instance_valid(player):
			hit_dir = (global_position - player.global_position).normalized()
		else:
			hit_dir = Vector2.RIGHT
	
	Health = maxi(0, Health - damage)
	print("Enemy hit for ", damage, " damage. Health: ", Health, "/", MaxHealth)
	
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			CombatEffects.spawn_blood(tree, hit_pos, hit_dir, damage)
	if enemysprite:
		CombatEffects.blink_sprite(enemysprite, blink_duration)
	
	damaged.emit(damage, hit_pos, hit_dir)
	
	if Health <= 0:
		die()
		return
	
	change_state(State.HIT)
	
	var kb_x = hit_dir.x
	if absf(kb_x) < 0.1:
		kb_x = 1.0 if (player != null and is_instance_valid(player) and player.global_position.x < global_position.x) else -1.0
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-80.0, hit_dir.y * knockback_force))


func die() -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	IsDead = true
	change_state(State.DEAD)
	
	print("Enemy Died")
	
	died.emit(heal_amount, global_position)
	if last_damage_source_team == 0 or last_damage_source_team == -1:
		CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count, custom_heal_per_orb)
	
	if enemysprite and enemysprite.sprite_frames and enemysprite.sprite_frames.has_animation("Death"):
		enemysprite.play("Death")
	else:
		call_deferred("queue_free")


func _on_stomp_detector_body_entered(body: Node2D) -> void:
	if IsDead or current_state == State.DEAD:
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


func _on_animation_finished() -> void:
	if not enemysprite:
		return
	if enemysprite.animation == "Death":
		call_deferred("queue_free")
