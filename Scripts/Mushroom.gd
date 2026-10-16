class_name Mushroom
extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(heal_amount: int, death_position: Vector2)

enum State { IDLE, WANDER, DETECT, CHASE, ATTACK, HIT, DEAD }

@onready var enemysprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hit_box: HitBox = $HitBox
@onready var hurt_box: HurtBox = $HurtBox
@onready var hit_box_collision: CollisionShape2D = $HitBox/CollisionShape2D
@onready var hurt_box_collision: CollisionShape2D = $HurtBox/CollisionShape2D
@onready var front_ray: RayCast2D = get_node_or_null("FrontRay")
@onready var back_ray: RayCast2D = get_node_or_null("BackRay")
@onready var ledge_ray: RayCast2D = get_node_or_null("LedgeRay")

# Movement & Physics
@export_group("Movement & Physics")
@export var chase_speed: float = 55.0
@export var wander_speed: float = 30.0
@export var speed: float = 55.0 # Kept for backwards compatibility
@export var gravity: float = 900.0
@export var attack_range: float = 36.0
@export var attack_cooldown: float = 1.0

# FSM Timers & Ledge Behavior
@export_group("State Machine & Ledge Detection")
@export var idle_time_min: float = 1.0
@export var idle_time_max: float = 2.5
@export var wander_time_min: float = 1.5
@export var wander_time_max: float = 3.0
@export var detect_time: float = 0.3
@export var chase_stops_at_ledge: bool = true

# Player Detection (RayCast2D)
@export_group("Player Detection (RayCast2D)")
@export var front_detection_range: float = 250.0
@export var back_detection_range: float = 100.0
@export var lose_target_time: float = 1.5
@export var debug_draw_rays: bool = false

# Combat & Health
@export_group("Combat & Health")
@export var max_health: int = 35
@export var health: int = 35
@export var attack_damage: int = 12
@export var heal_amount: int = 10
@export var orb_count: int = 5
@export var custom_heal_per_orb: int = 0

enum Tier { STANDARD, FODDER }
@export var tier: Tier = Tier.STANDARD

@export_group("Balance Integration")
@export var use_balance_table: bool = true
@export var balance_resource: Resource = null

# Attack Options & Selection (0-based inclusive frame windows)
@export_group("Attack Options")
@export var attack_options: Array[AttackOption] = []
@export var max_attack_repeats: int = 2

# Hit Reaction & Feedback
@export_group("Hit Reaction & Feedback")
@export var hit_stun_duration: float = 0.28
@export var knockback_force: float = 130.0
@export var blink_duration: float = 0.3

# FSM Safety Caps
@export_group("FSM Safety Caps")
@export var max_hit_time: float = 0.6
@export var max_attack_time: float = 1.2
@export var max_detect_time: float = 1.0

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
var idle_timer: float = 0.0
var wander_timer: float = 0.0
var detect_timer: float = 0.0
var lose_target_timer: float = 0.0
var facing: int = 1 # 1 = right, -1 = left
var player: Node2D = null
var last_damage_source_team: int = -1
var last_damage_source: Node = null


const EnemyBalanceScript = preload("res://Scripts/enemy_balance.gd")

func _ready() -> void:
	add_to_group("enemy")
	if get_parent():
		get_parent().add_to_group("enemy")
	
	if use_balance_table:
		var bal = balance_resource if balance_resource != null else EnemyBalanceScript.get_default_balance()
		if bal != null:
			var stats = bal.get_enemy_stats("mushroom")
			max_health = stats["max_health"]
			attack_damage = stats["attack_damage"]
			heal_amount = stats["heal_amount"]
			orb_count = stats["orb_count"]
	
	if tier == Tier.FODDER:
		max_health = 25
		attack_damage = 6
		heal_amount = 10
		orb_count = 5
		front_detection_range = 140.0
		back_detection_range = 60.0
		_apply_fodder_visuals()
	
	health = max_health
	
	if attack_options.is_empty():
		attack_options = [
			AttackOption.new("Attack", 60.0, 4, 7, 1.0, 0.0, 0.0, attack_cooldown),
			AttackOption.new("Attack2", 40.0, 4, 7, 1.0, 0.0, 0.0, attack_cooldown)
		]
	
	if hit_box:
		hit_box.damage = attack_damage
		hit_box.set_active(false)
		if not hit_box.hit_landed.is_connected(_on_hit_box_hit_landed):
			hit_box.hit_landed.connect(_on_hit_box_hit_landed)
	
	if enemysprite:
		if not enemysprite.animation_finished.is_connected(_on_animation_finished):
			enemysprite.animation_finished.connect(_on_animation_finished)
		if not enemysprite.frame_changed.is_connected(_on_frame_changed):
			enemysprite.frame_changed.connect(_on_frame_changed)
		if not enemysprite.animation_changed.is_connected(_on_animation_changed):
			enemysprite.animation_changed.connect(_on_animation_changed)
	
	_setup_rays()
	_update_facing(1)
	change_state(State.IDLE)


func _exit_tree() -> void:
	if hit_box and is_instance_valid(hit_box):
		hit_box.set_active(false)


func _setup_rays() -> void:
	if front_ray == null:
		front_ray = get_node_or_null("DetectionRays/FrontRay")
	if back_ray == null:
		back_ray = get_node_or_null("DetectionRays/BehindRay")
	if back_ray == null:
		back_ray = get_node_or_null("DetectionRays/BackRay")
	if back_ray == null:
		back_ray = get_node_or_null("BehindRay")
	
	if front_ray:
		front_ray.add_exception(self)
		front_ray.collision_mask = 1
		front_ray.collide_with_bodies = true
		front_ray.collide_with_areas = false
		front_ray.enabled = true
	
	if back_ray:
		back_ray.add_exception(self)
		back_ray.collision_mask = 1
		back_ray.collide_with_bodies = true
		back_ray.collide_with_areas = false
		back_ray.enabled = true
	
	if ledge_ray == null:
		ledge_ray = get_node_or_null("LedgeRay")
		if ledge_ray == null:
			ledge_ray = RayCast2D.new()
			ledge_ray.name = "LedgeRay"
			ledge_ray.position = Vector2(14.0 * facing, 20.0)
			ledge_ray.target_position = Vector2(0, 15.0)
			add_child(ledge_ray)
	
	if ledge_ray:
		ledge_ray.add_exception(self)
		ledge_ray.collision_mask = 1
		ledge_ray.collide_with_bodies = true
		ledge_ray.collide_with_areas = false
		ledge_ray.enabled = true
	
	_update_rays()


var _death_anim_done: bool = false

func _physics_process(delta: float) -> void:
	if IsDead or current_state == State.DEAD:
		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity * delta, 450.0)
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			move_and_slide()
		else:
			if _death_anim_done:
				call_deferred("queue_free")
		return
	
	_apply_gravity(delta)
	
	_state_timer += delta
	_check_safety_caps()
	
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
	
	_find_player()
	
	_update_state(current_state, delta)
	move_and_slide()
	
	if debug_draw_rays:
		queue_redraw()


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
			p = tree.root.find_child("Player", true, false)
			if p and p is Node2D:
				player = p as Node2D


func _is_player_collider(collider: Object) -> bool:
	if collider == null:
		return false
	if collider.is_in_group("player") or collider.name == "Player":
		return true
	if player != null and is_instance_valid(player) and collider == player:
		return true
	return false


func _check_ray(ray: RayCast2D) -> bool:
	if ray == null:
		return false
	ray.force_raycast_update()
	if ray.is_colliding():
		var col = ray.get_collider()
		if _is_player_collider(col):
			if player == null and col is Node2D:
				player = col as Node2D
			return true
	return false


func _is_ledge_ahead() -> bool:
	if not is_on_floor():
		return false
	if ledge_ray:
		ledge_ray.force_raycast_update()
		return not ledge_ray.is_colliding()
	return false


# ============================================================
# STATE MACHINE TRANSITIONS & UPDATE
# ============================================================

func change_state(new_state: State) -> void:
	if IsDead and new_state != State.DEAD:
		return
	if new_state == current_state:
		return
	
	# State exit logic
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
	
	current_state = new_state
	_state_timer = 0.0
	
	# State enter logic
	match current_state:
		State.IDLE:
			idle_timer = randf_range(idle_time_min, idle_time_max)
			velocity.x = 0.0
			if enemysprite:
				enemysprite.speed_scale = 1.0
				if enemysprite.animation != "Idle":
					enemysprite.play("Idle")
		
		State.WANDER:
			wander_timer = randf_range(wander_time_min, wander_time_max)
			var dir = 1 if randf() > 0.5 else -1
			_update_facing(dir)
			if _is_ledge_ahead():
				_update_facing(-dir)
			velocity.x = facing * wander_speed
			if enemysprite:
				enemysprite.speed_scale = wander_speed / chase_speed
				if enemysprite.animation != "Run":
					enemysprite.play("Run")
		
		State.DETECT:
			detect_timer = detect_time
			velocity.x = 0.0
			if enemysprite:
				enemysprite.speed_scale = 1.0
				if enemysprite.animation != "Idle":
					enemysprite.play("Idle")
		
		State.CHASE:
			lose_target_timer = lose_target_time
			if enemysprite:
				enemysprite.speed_scale = 1.0
				if enemysprite.animation != "Run":
					enemysprite.play("Run")
		
		State.ATTACK:
			if enemysprite:
				enemysprite.speed_scale = 1.0
			_start_attack()
		
		State.HIT:
			is_hit_stunned = true
			hit_stun_timer = hit_stun_duration
			if hit_box:
				hit_box.set_active(false)
			if enemysprite:
				enemysprite.speed_scale = 1.0
				if enemysprite.sprite_frames.has_animation("Hit"):
					enemysprite.play("Hit")
		
		State.DEAD:
			IsDead = true
			is_hit_stunned = false
			is_attacking = false
			_has_hit_current_swing = false
			_death_anim_done = false
			if hit_box:
				hit_box.set_active(false)
			if hurt_box:
				hurt_box.set_active(false)
			if player != null and is_instance_valid(player):
				add_collision_exception_with(player)
			if enemysprite:
				enemysprite.speed_scale = 1.0
				if enemysprite.sprite_frames.has_animation("Death"):
					enemysprite.play("Death")


func _update_state(state: State, delta: float) -> void:
	match state:
		State.IDLE:
			_process_idle(delta)
		State.WANDER:
			_process_wander(delta)
		State.DETECT:
			_process_detect(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HIT:
			_process_hit(delta)
		State.DEAD:
			pass


func _process_idle(delta: float) -> void:
	if _check_ray(front_ray):
		change_state(State.DETECT)
		return
	elif _check_ray(back_ray):
		_update_facing(-facing)
		change_state(State.DETECT)
		return
	
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	idle_timer -= delta
	if idle_timer <= 0.0:
		change_state(State.WANDER)


func _check_safety_caps() -> void:
	match current_state:
		State.HIT:
			if _state_timer > max_hit_time:
				push_warning("[%s FSM Safety] Hit state exceeded max duration (%.2fs). Forcing recovery." % [name, max_hit_time])
				is_hit_stunned = false
				hit_stun_timer = 0.0
				change_state(State.CHASE if (player != null and is_instance_valid(player) and player.get("IsDead") != true) else State.IDLE)
		State.ATTACK:
			if _state_timer > max_attack_time:
				push_warning("[%s FSM Safety] Attack state exceeded max duration (%.2fs). Forcing recovery." % [name, max_attack_time])
				is_attacking = false
				_has_hit_current_swing = false
				if hit_box:
					hit_box.set_active(false)
				change_state(State.CHASE if (player != null and is_instance_valid(player) and player.get("IsDead") != true) else State.IDLE)
		State.DETECT:
			if _state_timer > max_detect_time:
				push_warning("[%s FSM Safety] Detect state exceeded max duration (%.2fs). Forcing recovery." % [name, max_detect_time])
				change_state(State.CHASE if (player != null and is_instance_valid(player) and player.get("IsDead") != true) else State.IDLE)


func _process_wander(delta: float) -> void:
	if _check_ray(front_ray):
		change_state(State.DETECT)
		return
	elif _check_ray(back_ray):
		_update_facing(-facing)
		change_state(State.DETECT)
		return
	
	if is_on_wall() or _is_ledge_ahead():
		_update_facing(-facing)
		change_state(State.IDLE)
		return
	
	velocity.x = facing * wander_speed
	wander_timer -= delta
	if wander_timer <= 0.0:
		change_state(State.IDLE)


func _process_detect(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.get("IsDead") == true:
		player = null
		change_state(State.IDLE)
		return
	
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	
	var to_p = player.global_position.x - global_position.x
	if to_p > 5.0 and facing != 1:
		_update_facing(1)
	elif to_p < -5.0 and facing != -1:
		_update_facing(-1)
	
	var see_front = _check_ray(front_ray)
	var see_back = _check_ray(back_ray)
	if not see_front and not see_back:
		change_state(State.IDLE)
		return
	
	detect_timer -= delta
	if detect_timer <= 0.0:
		change_state(State.CHASE)


func _process_chase(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.get("IsDead") == true:
		player = null
		change_state(State.IDLE)
		return
	
	var see_front = _check_ray(front_ray)
	var see_back = _check_ray(back_ray)
	if see_front or see_back:
		lose_target_timer = lose_target_time
	else:
		lose_target_timer -= delta
		if lose_target_timer <= 0.0:
			change_state(State.IDLE)
			return
	
	var to_player = player.global_position - global_position
	var dist_total = to_player.length()
	
	if to_player.x > 5.0 and facing != 1:
		_update_facing(1)
	elif to_player.x < -5.0 and facing != -1:
		_update_facing(-1)
	
	if dist_total <= attack_range and attack_cooldown_timer <= 0.0:
		change_state(State.ATTACK)
		return
	
	if chase_stops_at_ledge and _is_ledge_ahead():
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		if enemysprite and enemysprite.animation != "Idle":
			enemysprite.play("Idle")
	else:
		if dist_total > (attack_range * 0.7):
			velocity.x = facing * chase_speed
			if enemysprite and enemysprite.animation != "Run":
				enemysprite.play("Run")
		else:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if enemysprite and enemysprite.animation != "Idle":
				enemysprite.play("Idle")


func _process_attack(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	_update_attack_hitbox()


func _process_hit(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	hit_stun_timer -= delta
	if hit_stun_timer <= 0.0:
		if _check_ray(front_ray) or _check_ray(back_ray) or (player != null and lose_target_timer > 0.0):
			change_state(State.CHASE)
		else:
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
	if ledge_ray:
		ledge_ray.position.x = 14.0 * facing
	
	_update_rays()


func _update_rays() -> void:
	if front_ray:
		front_ray.target_position = Vector2(front_detection_range * facing, 0)
	if back_ray:
		back_ray.target_position = Vector2(-back_detection_range * facing, 0)


# ============================================================
# ATTACK & HITBOX WINDOWS
# ============================================================

func _start_attack() -> void:
	is_attacking = true
	_has_hit_current_swing = false
	if hit_box:
		hit_box.set_active(false)
	
	var dist: float = global_position.distance_to(player.global_position) if player and is_instance_valid(player) else 0.0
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
		attack_cooldown_timer = attack_cooldown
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
	return Vector2i(-1, -1)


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
		if player != null and is_instance_valid(player):
			hit_dir = (global_position - player.global_position).normalized()
		else:
			hit_dir = Vector2(-facing, 0).normalized()
	
	health = maxi(0, health - damage)
	print("Mushroom hit for ", damage, " damage. Health: ", health, "/", max_health)
	
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			CombatEffects.spawn_blood(tree, hit_pos, hit_dir, damage)
	if enemysprite:
		if enemysprite.material is ShaderMaterial:
			var sm = enemysprite.material as ShaderMaterial
			var tween = enemysprite.create_tween()
			if tween:
				for i in range(3):
					tween.tween_method(func(val: float):
						if is_instance_valid(sm):
							sm.set_shader_parameter("flash_modifier", val)
					, 1.0, 0.0, blink_duration / 3.0)
				tween.finished.connect(func():
					if is_instance_valid(sm):
						sm.set_shader_parameter("flash_modifier", 0.0)
				)
		else:
			CombatEffects.blink_sprite(enemysprite, blink_duration)
	
	damaged.emit(damage, hit_pos, hit_dir)
	
	if health <= 0:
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
	
	print("Mushroom Died")
	
	died.emit(heal_amount, global_position)
	if last_damage_source_team == 0 or last_damage_source_team == -1:
		CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count, custom_heal_per_orb)
	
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
		_death_anim_done = true
		if is_on_floor():
			call_deferred("queue_free")
		else:
			var tree = get_tree()
			if tree != null:
				tree.create_timer(1.0).timeout.connect(func():
					if is_instance_valid(self):
						call_deferred("queue_free")
				)
			else:
				call_deferred("queue_free")
	elif anim == "Hit":
		if current_state == State.HIT and hit_stun_timer <= 0.0 and not IsDead:
			if _check_ray(front_ray) or _check_ray(back_ray) or (player != null and lose_target_timer > 0.0):
				change_state(State.CHASE)
			else:
				change_state(State.IDLE)
	elif anim in ["Attack", "Attack2"] or (current_attack_option != null and anim == current_attack_option.animation_name):
		if current_state == State.ATTACK:
			is_attacking = false
			_has_hit_current_swing = false
			if hit_box:
				hit_box.set_active(false)
			if not IsDead:
				if _check_ray(front_ray) or _check_ray(back_ray) or (player != null and lose_target_timer > 0.0):
					change_state(State.CHASE)
				else:
					change_state(State.IDLE)


func _draw() -> void:
	if not debug_draw_rays:
		return
	if front_ray:
		var f_col = Color.RED if front_ray.is_colliding() else Color.GREEN
		draw_line(front_ray.position, front_ray.position + front_ray.target_position, f_col, 2.0)
	if back_ray:
		var b_col = Color.ORANGE if back_ray.is_colliding() else Color.CYAN
		draw_line(back_ray.position, back_ray.position + back_ray.target_position, b_col, 2.0)
	if ledge_ray:
		var l_col = Color.GREEN if ledge_ray.is_colliding() else Color.RED
		draw_line(ledge_ray.position, ledge_ray.position + ledge_ray.target_position, l_col, 2.0)


func _apply_fodder_visuals() -> void:
	if enemysprite:
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://Shaders/variant_tint.gdshader")
		mat.set_shader_parameter("tint_color", Color(0.7, 0.9, 0.4, 1.0))
		mat.set_shader_parameter("tint_strength", 0.65)
		mat.set_shader_parameter("flash_modifier", 0.0)
		enemysprite.material = mat
		enemysprite.scale = Vector2(0.85, 0.85)
		enemysprite.speed_scale = 0.82

