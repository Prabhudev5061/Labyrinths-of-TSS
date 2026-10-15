class_name Goblin
extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(heal_amount: int, death_position: Vector2)
signal hired_as_ally()

enum State { IDLE, WANDER, FOLLOW, CHASE, JUMP, GRAPPLE, ATTACK, HIT, DEAD }

@onready var enemysprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hit_box: HitBox = $HitBox
@onready var hurt_box: HurtBox = $HurtBox
@onready var hit_box_collision: CollisionShape2D = $HitBox/CollisionShape2D
@onready var hurt_box_collision: CollisionShape2D = $HurtBox/CollisionShape2D
@onready var grapple_line: Line2D = get_node_or_null("GrappleLine")
@onready var wall_ray: RayCast2D = get_node_or_null("WallRay")
@onready var ledge_ray: RayCast2D = get_node_or_null("LedgeRay")
@onready var gap_ray: RayCast2D = get_node_or_null("GapRay")
@onready var interactable: Interactable = get_node_or_null("Interactable")

# Movement & Physics
@export_group("Movement & Physics")
@export var move_speed: float = 70.0
@export var follow_speed: float = 75.0
@export var jump_velocity: float = -280.0
@export var gravity: float = 900.0
@export var attack_range: float = 38.0
@export var follow_distance_min: float = 32.0
@export var follow_distance_max: float = 60.0

# Grapple Mechanics
@export_group("Grapple Mechanics")
@export var max_grapple_reach: float = 140.0
@export var grapple_pull_speed: float = 300.0
@export var grapple_release_boost: Vector2 = Vector2(100.0, -120.0)

# Companion / Hiring
@export_group("Companion / Hiring")
@export var is_hired: bool = false
@export var hire_cost: int = 1

# Combat & Health
@export_group("Combat & Health")
@export var max_health: int = 60
@export var health: int = 60
@export var attack_damage: int = 12
@export var heal_amount: int = 6
@export var orb_count: int = 3
@export var custom_heal_per_orb: int = 0

@export_group("Balance Integration")
@export var use_balance_table: bool = true
@export var balance_resource: Resource = null

# Attack Options & Selection (0-based inclusive frame windows)
@export_group("Attack Options")
@export var attack_options: Array[AttackOption] = []
@export var max_attack_repeats: int = 2

# Hit Reaction & Feedback
@export_group("Hit Reaction & Feedback")
@export var hit_stun_duration: float = 0.25
@export var knockback_force: float = 130.0
@export var blink_duration: float = 0.3

# FSM Safety Caps
@export_group("FSM Safety Caps")
@export var max_hit_time: float = 0.6
@export var max_attack_time: float = 1.2
@export var max_jump_time: float = 1.5
@export var max_grapple_time: float = 2.0

var _state_timer: float = 0.0

# Runtime State
var current_state: State = State.IDLE
var IsDead: bool = false
var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0
var is_attacking: bool = false
var _has_hit_current_swing: bool = false
var attack_cooldown_timer: float = 0.0
var current_attack_option: AttackOption = null
var last_attack_name: String = ""
var attack_repeat_count: int = 0
var facing: int = 1 # 1 = right, -1 = left

var player: Node2D = null
var combat_target: Node2D = null
var spawn_position: Vector2 = Vector2.ZERO

# Grapple Runtime
var _is_grappling: bool = false
var _releasing_grapple: bool = false
var _grapple_target_block: Node2D = null
var _grapple_target_pos: Vector2 = Vector2.ZERO

# Stuck Detection
var _last_position: Vector2 = Vector2.ZERO
var _stuck_timer: float = 0.0

# Damage tracking
var last_damage_source_team: int = -1
var last_damage_source: Node = null

const EnemyBalanceScript = preload("res://Scripts/enemy_balance.gd")


func _ready() -> void:
	spawn_position = global_position
	_last_position = global_position
	
	if use_balance_table:
		var bal = balance_resource if balance_resource != null else EnemyBalanceScript.get_default_balance()
		if bal != null:
			var stats = bal.get_enemy_stats("goblin")
			max_health = stats["max_health"]
			attack_damage = stats["attack_damage"]
			heal_amount = stats["heal_amount"]
			orb_count = stats["orb_count"]
	
	health = max_health
	
	if attack_options.is_empty():
		attack_options = [
			AttackOption.new("Attack", 60.0, 4, 7, 1.0, 0.0, 0.0, 1.0),
			AttackOption.new("Attack2", 40.0, 4, 7, 1.0, 0.0, 0.0, 1.0)
		]
	
	_setup_nodes()
	_apply_team_and_group()
	
	if enemysprite:
		if not enemysprite.animation_finished.is_connected(_on_animation_finished):
			enemysprite.animation_finished.connect(_on_animation_finished)
		if not enemysprite.frame_changed.is_connected(_on_frame_changed):
			enemysprite.frame_changed.connect(_on_frame_changed)
		if not enemysprite.animation_changed.is_connected(_on_animation_changed):
			enemysprite.animation_changed.connect(_on_animation_changed)
	
	if hit_box:
		hit_box.damage = attack_damage
		hit_box.set_active(false)
		if not hit_box.hit_landed.is_connected(_on_hit_box_hit_landed):
			hit_box.hit_landed.connect(_on_hit_box_hit_landed)
	
	if interactable:
		interactable.prompt_text = "Hire Goblin (1 Coin)"
		if not interactable.interacted.is_connected(_on_interacted):
			interactable.interacted.connect(_on_interacted)
	
	_update_facing(1)
	change_state(State.IDLE)


func _setup_nodes() -> void:
	if grapple_line == null:
		grapple_line = get_node_or_null("GrappleLine")
		if grapple_line == null:
			grapple_line = Line2D.new()
			grapple_line.name = "GrappleLine"
			grapple_line.width = 2.0
			grapple_line.default_color = Color(0.2, 0.8, 0.4, 0.9)
			grapple_line.visible = false
			add_child(grapple_line)
	
	if wall_ray == null:
		wall_ray = get_node_or_null("WallRay")
		if wall_ray == null:
			wall_ray = RayCast2D.new()
			wall_ray.name = "WallRay"
			wall_ray.position = Vector2(10 * facing, 4)
			wall_ray.target_position = Vector2(16 * facing, 0)
			wall_ray.collision_mask = 1
			add_child(wall_ray)
	
	if ledge_ray == null:
		ledge_ray = get_node_or_null("LedgeRay")
		if ledge_ray == null:
			ledge_ray = RayCast2D.new()
			ledge_ray.name = "LedgeRay"
			ledge_ray.position = Vector2(14 * facing, 20)
			ledge_ray.target_position = Vector2(0, 16)
			ledge_ray.collision_mask = 1
			add_child(ledge_ray)
	
	if gap_ray == null:
		gap_ray = get_node_or_null("GapRay")
		if gap_ray == null:
			gap_ray = RayCast2D.new()
			gap_ray.name = "GapRay"
			gap_ray.position = Vector2(30 * facing, 20)
			gap_ray.target_position = Vector2(0, 16)
			gap_ray.collision_mask = 1
			add_child(gap_ray)


func _apply_team_and_group() -> void:
	if is_hired:
		if is_in_group("enemy"):
			remove_from_group("enemy")
		add_to_group("ally")
		add_to_group("goblin")
		if hit_box:
			hit_box.team = HitBox.Team.PLAYER
		if hurt_box:
			hurt_box.team = HurtBox.Team.PLAYER
		if interactable:
			interactable.is_interactable = false
		if player != null and is_instance_valid(player):
			add_collision_exception_with(player)
	else:
		if is_in_group("ally"):
			remove_from_group("ally")
		add_to_group("enemy")
		add_to_group("goblin")
		if hit_box:
			hit_box.team = HitBox.Team.ENEMY
		if hurt_box:
			hurt_box.team = HurtBox.Team.ENEMY
		if interactable:
			interactable.is_interactable = true


func _physics_process(delta: float) -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	_find_player()
	
	if is_hired and player != null and is_instance_valid(player):
		add_collision_exception_with(player)
	
	if current_state != State.GRAPPLE:
		_apply_gravity(delta)
	
	_state_timer += delta
	_check_safety_caps()
	
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
	
	_update_target()
	_update_stuck_check(delta)
	
	_update_state(current_state, delta)
	move_and_slide()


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


func _update_target() -> void:
	if is_hired:
		# Ally Goblin looks for nearest active enemy
		var nearest_enemy: Node2D = null
		var min_d: float = 180.0
		if is_inside_tree():
			var tree = get_tree()
			if tree:
				var enemies = tree.get_nodes_in_group("enemy")
				for e in enemies:
					if e == self or not is_instance_valid(e):
						continue
					if e is Node2D and e.get("IsDead") != true:
						var d = global_position.distance_to(e.global_position)
						if d < min_d:
							min_d = d
							nearest_enemy = e as Node2D
		combat_target = nearest_enemy
	else:
		# Hostile Goblin targets player
		combat_target = player if (player != null and is_instance_valid(player) and player.get("IsDead") != true) else null


func _update_stuck_check(delta: float) -> void:
	if current_state in [State.FOLLOW, State.CHASE]:
		if global_position.distance_to(_last_position) < 5.0:
			_stuck_timer += delta
			if _stuck_timer >= 5.0:
				_stuck_timer = 0.0
				_handle_stuck_recovery()
		else:
			_stuck_timer = 0.0
			_last_position = global_position
	else:
		_stuck_timer = 0.0
		_last_position = global_position


func _handle_stuck_recovery() -> void:
	if is_hired and player != null and is_instance_valid(player):
		global_position = player.global_position + Vector2(-24 * facing, -10)
		velocity = Vector2.ZERO
		change_state(State.IDLE)
	elif not is_hired and combat_target != null and is_instance_valid(combat_target):
		_try_jump_or_grapple()


# ============================================================
# INTERACTION & HIRING
# ============================================================

func _on_interacted(interacting_player: Node2D) -> void:
	if is_hired or IsDead or current_state == State.DEAD:
		return
	
	if GameState.get_wallet() >= hire_cost:
		if GameState.spend_coins(hire_cost):
			hire(interacting_player)


func hire(hiring_player: Node2D = null) -> void:
	if is_hired:
		return
	if hiring_player != null:
		player = hiring_player
	
	is_hired = true
	_apply_team_and_group()
	hired_as_ally.emit()
	
	# Visual blink feedback to indicate ally conversion
	if enemysprite:
		CombatEffects.blink_sprite(enemysprite, 0.4, Color(0.4, 1.0, 0.5))
	
	change_state(State.IDLE)


# ============================================================
# STATE MACHINE TRANSITIONS & UPDATE
# ============================================================

func change_state(new_state: State) -> void:
	if IsDead and new_state != State.DEAD:
		return
	if new_state == current_state:
		return
	
	# Exit logic
	match current_state:
		State.ATTACK:
			is_attacking = false
			_has_hit_current_swing = false
			current_attack_option = null
			if hit_box:
				hit_box.set_active(false)
		State.HIT:
			is_hit_stunned = false
			hit_stun_timer = 0.0
		State.GRAPPLE:
			_release_grapple()
	
	current_state = new_state
	_state_timer = 0.0
	
	# Enter logic
	match current_state:
		State.IDLE:
			velocity.x = 0.0
			if enemysprite and enemysprite.animation != "Idle":
				enemysprite.play("Idle")
		
		State.WANDER:
			var dir = 1 if randf() > 0.5 else -1
			_update_facing(dir)
			velocity.x = facing * (move_speed * 0.6)
			if enemysprite and enemysprite.animation != "Run":
				enemysprite.play("Run")
		
		State.FOLLOW:
			if enemysprite and enemysprite.animation != "Run":
				enemysprite.play("Run")
		
		State.CHASE:
			if enemysprite and enemysprite.animation != "Run":
				enemysprite.play("Run")
		
		State.JUMP:
			velocity.y = jump_velocity
			if enemysprite and enemysprite.animation != "Run":
				enemysprite.play("Run")
		
		State.GRAPPLE:
			velocity = Vector2.ZERO
			if enemysprite and enemysprite.animation != "Run":
				enemysprite.play("Run")
		
		State.ATTACK:
			_start_attack()
		
		State.HIT:
			is_hit_stunned = true
			hit_stun_timer = hit_stun_duration
			if hit_box:
				hit_box.set_active(false)
			if enemysprite and enemysprite.sprite_frames.has_animation("Hit"):
				enemysprite.play("Hit")
		
		State.DEAD:
			IsDead = true
			is_hit_stunned = false
			is_attacking = false
			_has_hit_current_swing = false
			velocity = Vector2.ZERO
			if hit_box:
				hit_box.set_active(false)
			if hurt_box:
				hurt_box.set_active(false)
			if collision_shape:
				collision_shape.set_deferred("disabled", true)
			if enemysprite and enemysprite.sprite_frames.has_animation("Death"):
				enemysprite.play("Death")


func _update_state(state: State, delta: float) -> void:
	match state:
		State.IDLE:
			_process_idle(delta)
		State.WANDER:
			_process_wander(delta)
		State.FOLLOW:
			_process_follow(delta)
		State.CHASE:
			_process_chase(delta)
		State.JUMP:
			_process_jump(delta)
		State.GRAPPLE:
			_process_grapple(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HIT:
			_process_hit(delta)
		State.DEAD:
			pass


func _process_idle(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	
	if is_hired:
		# If enemy nearby, chase enemy
		if combat_target != null and is_instance_valid(combat_target):
			change_state(State.CHASE)
			return
		# If player is far, follow player
		if player != null and is_instance_valid(player):
			var dist_to_p = global_position.distance_to(player.global_position)
			if dist_to_p > follow_distance_max:
				change_state(State.FOLLOW)
				return
	else:
		# Hostile: if player is within detection range, chase
		if combat_target != null and is_instance_valid(combat_target):
			var dist = global_position.distance_to(combat_target.global_position)
			if dist < 200.0:
				change_state(State.CHASE)
				return


func _process_wander(delta: float) -> void:
	velocity.x = facing * (move_speed * 0.6)
	if is_on_wall() or _is_ledge_ahead():
		_update_facing(-facing)
	
	if combat_target != null and is_instance_valid(combat_target):
		change_state(State.CHASE)
		return


func _process_follow(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		change_state(State.IDLE)
		return
	
	# If enemy enters range while following, switch to attack enemy!
	if combat_target != null and is_instance_valid(combat_target):
		change_state(State.CHASE)
		return
	
	var diff_x = player.global_position.x - global_position.x
	var dist_total = global_position.distance_to(player.global_position)
	
	if dist_total <= follow_distance_min:
		change_state(State.IDLE)
		return
	
	var dir = 1 if diff_x > 0 else -1
	_update_facing(dir)
	velocity.x = facing * follow_speed
	
	# Navigation checks: Wall hop or gap jump or grapple
	if is_on_floor():
		if _is_wall_ahead():
			change_state(State.JUMP)
			return
		if _is_gap_ahead():
			change_state(State.JUMP)
			return
		if player.global_position.y < global_position.y - 45.0:
			if _try_grapple_toward(player.global_position):
				return


func _process_chase(delta: float) -> void:
	if combat_target == null or not is_instance_valid(combat_target) or combat_target.get("IsDead") == true:
		combat_target = null
		change_state(State.FOLLOW if is_hired else State.IDLE)
		return
	
	var diff_x = combat_target.global_position.x - global_position.x
	var dist_total = global_position.distance_to(combat_target.global_position)
	
	var dir = 1 if diff_x > 0 else -1
	_update_facing(dir)
	
	if dist_total <= attack_range and attack_cooldown_timer <= 0.0:
		change_state(State.ATTACK)
		return
	
	velocity.x = facing * move_speed
	
	# Navigation checks: Wall hop or gap jump or grapple
	if is_on_floor():
		if _is_wall_ahead():
			change_state(State.JUMP)
			return
		if _is_gap_ahead():
			change_state(State.JUMP)
			return
		if combat_target.global_position.y < global_position.y - 40.0:
			if _try_grapple_toward(combat_target.global_position):
				return


func _process_jump(delta: float) -> void:
	# Maintain horizontal movement while airborne
	velocity.x = facing * move_speed
	if is_on_floor() and velocity.y >= 0.0:
		change_state(State.CHASE if combat_target != null else (State.FOLLOW if is_hired else State.IDLE))


func _process_grapple(delta: float) -> void:
	if not _is_grappling or _grapple_target_pos == Vector2.ZERO:
		change_state(State.CHASE if combat_target != null else (State.FOLLOW if is_hired else State.IDLE))
		return
	
	# Update visible grapple cable
	if grapple_line:
		grapple_line.clear_points()
		grapple_line.add_point(to_local(global_position))
		grapple_line.add_point(to_local(_grapple_target_pos))
	
	var to_target = (_grapple_target_pos - global_position)
	var dist = to_target.length()
	
	if dist < 22.0 or _state_timer > max_grapple_time:
		# Reached anchor, release with forward/upward boost
		velocity = Vector2(facing * grapple_release_boost.x, grapple_release_boost.y)
		change_state(State.CHASE if combat_target != null else (State.FOLLOW if is_hired else State.IDLE))
		return
	
	velocity = to_target.normalized() * grapple_pull_speed


func _process_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_update_attack_hitbox()


func _process_hit(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	hit_stun_timer -= delta
	if hit_stun_timer <= 0.0:
		change_state(State.CHASE if combat_target != null else (State.FOLLOW if is_hired else State.IDLE))


func _check_safety_caps() -> void:
	match current_state:
		State.HIT:
			if _state_timer > max_hit_time:
				push_warning("[%s FSM Safety] Hit state exceeded max duration." % name)
				change_state(State.CHASE if combat_target != null else State.IDLE)
		State.ATTACK:
			if _state_timer > max_attack_time:
				push_warning("[%s FSM Safety] Attack state exceeded max duration." % name)
				change_state(State.CHASE if combat_target != null else State.IDLE)
		State.JUMP:
			if _state_timer > max_jump_time:
				push_warning("[%s FSM Safety] Jump state exceeded max duration." % name)
				change_state(State.CHASE if combat_target != null else State.IDLE)
		State.GRAPPLE:
			if _state_timer > max_grapple_time:
				push_warning("[%s FSM Safety] Grapple state exceeded max duration." % name)
				change_state(State.CHASE if combat_target != null else State.IDLE)


# ============================================================
# NAVIGATION & GRAPPLE
# ============================================================

func _is_wall_ahead() -> bool:
	if wall_ray:
		wall_ray.force_raycast_update()
		return wall_ray.is_colliding()
	return is_on_wall()


func _is_ledge_ahead() -> bool:
	if not is_on_floor():
		return false
	if ledge_ray:
		ledge_ray.force_raycast_update()
		return not ledge_ray.is_colliding()
	return false


func _is_gap_ahead() -> bool:
	if not is_on_floor():
		return false
	if gap_ray:
		gap_ray.force_raycast_update()
		return not gap_ray.is_colliding()
	return false


func _try_jump_or_grapple() -> void:
	if _try_grapple_toward(combat_target.global_position if combat_target else global_position + Vector2(facing * 80, -50)):
		return
	change_state(State.JUMP)


func _try_grapple_toward(target_pos: Vector2) -> bool:
	if _is_grappling or _releasing_grapple:
		return false
	
	var best_block: Node2D = null
	var min_d: float = max_grapple_reach
	
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			var blocks = tree.get_nodes_in_group("grapple_block")
			for b in blocks:
				if b is Node2D:
					var b_pos = b.global_position
					var d = global_position.distance_to(b_pos)
					if d <= max_grapple_reach:
						# Prefer blocks that are higher than Goblin and in the direction of target
						var dir_to_b = (b_pos - global_position).normalized()
						var dir_to_t = (target_pos - global_position).normalized()
						if dir_to_b.dot(dir_to_t) > -0.2:
							if d < min_d:
								min_d = d
								best_block = b as Node2D
	
	if best_block != null:
		_start_grapple(best_block)
		return true
	return false


func _start_grapple(block: Node2D) -> void:
	_is_grappling = true
	_releasing_grapple = false
	_grapple_target_block = block
	_grapple_target_pos = block.global_position
	
	if block.has_method("set_grappled"):
		block.set_grappled(true)
	
	if grapple_line:
		grapple_line.visible = true
	
	change_state(State.GRAPPLE)


func _release_grapple() -> void:
	if _releasing_grapple:
		return
	_releasing_grapple = true
	_is_grappling = false
	
	if _grapple_target_block != null and is_instance_valid(_grapple_target_block):
		if _grapple_target_block.has_method("set_grappled"):
			_grapple_target_block.set_grappled(false)
	
	_grapple_target_block = null
	_grapple_target_pos = Vector2.ZERO
	
	if grapple_line:
		grapple_line.clear_points()
		grapple_line.visible = false
	
	_releasing_grapple = false


## Recover safely when falling into void or KillZone
func recover_from_void() -> void:
	if is_hired and player != null and is_instance_valid(player):
		global_position = player.global_position + Vector2(-28 * facing, -12)
		velocity = Vector2.ZERO
		change_state(State.IDLE)
	else:
		global_position = spawn_position
		velocity = Vector2.ZERO
		change_state(State.IDLE)


# ============================================================
# FACING & RAYS
# ============================================================

func _update_facing(new_facing: int) -> void:
	facing = new_facing
	if enemysprite:
		enemysprite.flip_h = (facing < 0)
	
	if hit_box_collision:
		hit_box_collision.position.x = abs(hit_box_collision.position.x) * facing
	if collision_shape:
		collision_shape.position.x = abs(collision_shape.position.x) * facing
	if hurt_box_collision:
		hurt_box_collision.position.x = abs(hurt_box_collision.position.x) * facing
	if wall_ray:
		wall_ray.position.x = 10.0 * facing
		wall_ray.target_position = Vector2(16.0 * facing, 0)
	if ledge_ray:
		ledge_ray.position.x = 14.0 * facing
	if gap_ray:
		gap_ray.position.x = 30.0 * facing


# ============================================================
# ATTACK & HITBOX WINDOWS
# ============================================================

func _start_attack() -> void:
	is_attacking = true
	_has_hit_current_swing = false
	if hit_box:
		hit_box.set_active(false)
	
	var dist: float = global_position.distance_to(combat_target.global_position) if combat_target and is_instance_valid(combat_target) else 0.0
	var opt: AttackOption = AttackPicker.pick(attack_options, last_attack_name, attack_repeat_count, dist, max_attack_repeats)
	current_attack_option = opt
	
	var anim: String = "Attack"
	if opt:
		anim = opt.animation_name
		if opt.animation_name == last_attack_name:
			attack_repeat_count += 1
		else:
			last_attack_name = opt.animation_name
			attack_repeat_count = 1
		attack_cooldown_timer = opt.cooldown_after
		if hit_box:
			hit_box.damage = int(round(attack_damage * opt.damage_multiplier))
	else:
		attack_cooldown_timer = 1.0
		if hit_box:
			hit_box.damage = attack_damage
	
	if enemysprite and enemysprite.sprite_frames.has_animation(anim):
		enemysprite.play(anim)
	elif enemysprite and enemysprite.sprite_frames.has_animation("Attack"):
		enemysprite.play("Attack")
	
	_update_attack_hitbox()


func _get_active_frames_for_anim(anim: String) -> Vector2i:
	if current_attack_option != null and current_attack_option.animation_name == anim:
		return Vector2i(current_attack_option.active_start, current_attack_option.active_end)
	for opt in attack_options:
		if opt != null and opt.animation_name == anim:
			return Vector2i(opt.active_start, opt.active_end)
	return Vector2i(4, 7) # Default frames 4 to 7


func _update_attack_hitbox() -> void:
	if hit_box == null or not is_instance_valid(hit_box):
		return
	
	if current_state != State.ATTACK or not is_attacking or IsDead or is_hit_stunned or enemysprite == null:
		hit_box.set_active(false)
		return
	
	if _has_hit_current_swing:
		hit_box.set_active(false)
		return
	
	var anim = enemysprite.animation
	var frame = enemysprite.frame
	var window = _get_active_frames_for_anim(anim)
	
	if window.x >= 0 and window.y >= 0 and frame >= window.x and frame <= window.y:
		hit_box.set_active(true)
	else:
		hit_box.set_active(false)


func _on_frame_changed() -> void:
	_update_attack_hitbox()


func _on_animation_changed() -> void:
	if enemysprite == null:
		return
	var anim = enemysprite.animation
	var is_atk = false
	if current_attack_option != null and current_attack_option.animation_name == anim:
		is_atk = true
	else:
		for opt in attack_options:
			if opt != null and opt.animation_name == anim:
				is_atk = true
				break
	if not is_atk:
		is_attacking = false
		_has_hit_current_swing = false
		if hit_box:
			hit_box.set_active(false)


func _on_hit_box_hit_landed(_target: Node) -> void:
	_has_hit_current_swing = true
	if hit_box:
		hit_box.set_active(false)


# ============================================================
# DAMAGE & DEATH
# ============================================================

func take_damage(damage: int, hit_position: Vector2 = Vector2.INF, hit_direction: Vector2 = Vector2.ZERO) -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	var hit_pos = hit_position if hit_position != Vector2.INF else global_position
	var hit_dir = hit_direction
	if hit_dir == Vector2.ZERO:
		if combat_target != null and is_instance_valid(combat_target):
			hit_dir = (global_position - combat_target.global_position).normalized()
		else:
			hit_dir = Vector2(-facing, 0).normalized()
	
	health = maxi(0, health - damage)
	print("Goblin hit for ", damage, " damage. Health: ", health, "/", max_health)
	
	var tree = get_tree()
	if tree:
		CombatEffects.spawn_blood(tree, hit_pos, hit_dir, damage)
	if enemysprite:
		CombatEffects.blink_sprite(enemysprite, blink_duration)
	
	damaged.emit(damage, hit_pos, hit_dir)
	
	if health <= 0:
		die()
		return
	
	change_state(State.HIT)
	
	var kb_x = hit_dir.x
	if absf(kb_x) < 0.1:
		kb_x = -float(facing)
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-80.0, hit_dir.y * knockback_force))


func die() -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	IsDead = true
	change_state(State.DEAD)
	print("Goblin Died")
	
	# Only spawn heal orbs if Goblin died as an enemy killed by player
	if not is_hired and (last_damage_source_team == 0 or last_damage_source_team == -1):
		died.emit(heal_amount, global_position)
		CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count, custom_heal_per_orb)
	else:
		died.emit(0, global_position)
	
	if enemysprite:
		if enemysprite.sprite_frames.has_animation("Death"):
			enemysprite.play("Death")
		else:
			call_deferred("queue_free")
	else:
		call_deferred("queue_free")


func _on_animation_finished() -> void:
	if not enemysprite:
		return
	
	var anim = enemysprite.animation
	if anim == "Death":
		call_deferred("queue_free")
	elif anim == "Hit":
		if current_state == State.HIT and hit_stun_timer <= 0.0 and not IsDead:
			change_state(State.CHASE if combat_target != null else (State.FOLLOW if is_hired else State.IDLE))
	elif anim in ["Attack", "Attack2"] or (current_attack_option != null and anim == current_attack_option.animation_name):
		if current_state == State.ATTACK:
			is_attacking = false
			_has_hit_current_swing = false
			if hit_box:
				hit_box.set_active(false)
			if not IsDead:
				change_state(State.CHASE if combat_target != null else (State.FOLLOW if is_hired else State.IDLE))
