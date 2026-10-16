class_name FlyingEye
extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(heal_amount: int, death_position: Vector2)

enum Variant { MELEE, PROJECTILE }
enum State { IDLE, WANDER, DETECT, CHASE, ATTACK, HIT, DEAD }

@export_group("Variant Configuration")
@export var variant: Variant = Variant.MELEE

@onready var enemysprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hit_box: HitBox = $HitBox
@onready var hurt_box: HurtBox = $HurtBox
@onready var hit_box_collision: CollisionShape2D = $HitBox/CollisionShape2D
@onready var hurt_box_collision: CollisionShape2D = $HurtBox/CollisionShape2D
@onready var front_ray: RayCast2D = get_node_or_null("DetectionRays/FrontMeleeRay")
@onready var range_ray: RayCast2D = get_node_or_null("DetectionRays/FrontRangeRay")
@onready var back_ray: RayCast2D = get_node_or_null("DetectionRays/BehindRay")
@onready var muzzle: Marker2D = get_node_or_null("Muzzle")

# Movement & Flying Physics
@export_group("Movement & Flying Physics")
@export var fly_speed: float = 65.0
@export var wander_speed: float = 35.0
@export var dash_speed: float = 220.0
@export var attack_range: float = 42.0
@export var shoot_range_min: float = 90.0
@export var shoot_range_max: float = 140.0
@export var attack_cooldown: float = 1.4

# FSM Timers
@export_group("State Machine & Timers")
@export var idle_time_min: float = 1.0
@export var idle_time_max: float = 2.0
@export var wander_time_min: float = 1.5
@export var wander_time_max: float = 3.0
@export var detect_time: float = 0.3
@export var camera_bound_margin_y: float = 30.0

# Combat & Health
@export_group("Combat & Health")
@export var max_health: int = 40
@export var health: int = 40
@export var attack_damage: int = 16
@export var heal_amount: int = 5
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
@export var hit_stun_duration: float = 0.25
@export var knockback_force: float = 130.0
@export var blink_duration: float = 0.3

# FSM Safety Caps
@export_group("FSM Safety Caps")
@export var max_hit_time: float = 0.6
@export var max_attack_time: float = 1.4
@export var max_detect_time: float = 1.0

@export_group("Death Physics")
@export var fall_on_death: bool = true

var _state_timer: float = 0.0

# Runtime State
var current_state: State = State.IDLE
var IsDead: bool = false
var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0
var is_attacking: bool = false
var _has_hit_current_swing: bool = false
var _has_spawned_projectile: bool = false
var attack_cooldown_timer: float = 0.0
var current_attack_option: AttackOption = null
var last_attack_name: String = ""
var attack_repeat_count: int = 0
var idle_timer: float = 0.0
var wander_timer: float = 0.0
var detect_timer: float = 0.0
var facing: int = 1 # 1 = right, -1 = left

var player: Node2D = null
var _hover_time: float = 0.0
var _wander_target_dir: Vector2 = Vector2.ZERO
var _dash_direction: Vector2 = Vector2.ZERO

# Damage tracking
var last_damage_source_team: int = -1
var last_damage_source: Node = null
var _original_material: Material = null

const PROJECTILE_SCENE = preload("res://Scenes/FlyingEye_projectile.tscn")
const PURPLE_SHADER = preload("res://Shaders/purple_tint.gdshader")
const EnemyBalanceScript = preload("res://Scripts/enemy_balance.gd")


func _ready() -> void:
	add_to_group("enemy")
	if get_parent():
		get_parent().add_to_group("enemy")
	
	if use_balance_table:
		var bal = balance_resource if balance_resource != null else EnemyBalanceScript.get_default_balance()
		if bal != null:
			var stats_key = "flyingeye_melee" if variant == Variant.MELEE else "flyingeye_projectile"
			var stats = bal.get_enemy_stats(stats_key)
			max_health = stats["max_health"]
			attack_damage = stats["attack_damage"]
			heal_amount = stats["heal_amount"]
			orb_count = stats["orb_count"]
	
	if tier == Tier.FODDER:
		max_health = 20
		attack_damage = 6
		heal_amount = 10
		orb_count = 5
		if variant != Variant.PROJECTILE:
			_apply_fodder_visuals()
	
	health = max_health
	
	if attack_options.is_empty():
		if variant == Variant.MELEE:
			attack_options = [
				AttackOption.new("Attack", 60.0, 4, 7, 1.0, 0.0, 0.0, attack_cooldown),
				AttackOption.new("Attack2", 40.0, 4, 7, 1.0, 0.0, 0.0, attack_cooldown)
			]
		else:
			attack_options = [
				AttackOption.new("Attack3", 100.0, 3, 5, 1.0, 0.0, 0.0, attack_cooldown)
			]
	
	if variant == Variant.PROJECTILE:
		_apply_purple_shader()
	
	if hit_box:
		hit_box.team = HitBox.Team.ENEMY
		hit_box.damage = attack_damage
		hit_box.set_active(false)
		if not hit_box.hit_landed.is_connected(_on_hit_box_hit_landed):
			hit_box.hit_landed.connect(_on_hit_box_hit_landed)
	
	if hurt_box:
		hurt_box.team = HurtBox.Team.ENEMY
	
	if enemysprite:
		if not enemysprite.animation_finished.is_connected(_on_animation_finished):
			enemysprite.animation_finished.connect(_on_animation_finished)
		if not enemysprite.frame_changed.is_connected(_on_frame_changed):
			enemysprite.frame_changed.connect(_on_frame_changed)
		if not enemysprite.animation_changed.is_connected(_on_animation_changed):
			enemysprite.animation_changed.connect(_on_animation_changed)
	
	_update_facing(1)
	change_state(State.IDLE)


func _apply_purple_shader() -> void:
	if enemysprite:
		if enemysprite.material is ShaderMaterial:
			_original_material = enemysprite.material
		else:
			var mat = ShaderMaterial.new()
			mat.shader = PURPLE_SHADER
			mat.set_shader_parameter("tint_color", Color(0.78, 0.25, 0.98, 1.0))
			enemysprite.material = mat
			_original_material = mat


func _apply_fodder_visuals() -> void:
	if enemysprite:
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://Shaders/variant_tint.gdshader")
		mat.set_shader_parameter("tint_color", Color(0.7, 0.9, 0.4, 1.0))
		mat.set_shader_parameter("tint_strength", 0.65)
		mat.set_shader_parameter("flash_modifier", 0.0)
		enemysprite.material = mat
		_original_material = mat
		enemysprite.scale = Vector2(0.85, 0.85)
		enemysprite.speed_scale = 0.82



var _death_anim_done: bool = false

func _physics_process(delta: float) -> void:
	if IsDead or current_state == State.DEAD:
		if fall_on_death and not is_on_floor():
			velocity.y = minf(velocity.y + 600.0 * delta, 400.0)
			velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
			move_and_slide()
		else:
			if _death_anim_done:
				call_deferred("queue_free")
		return
	
	_hover_time += delta
	_state_timer += delta
	_check_safety_caps()
	
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
	
	_find_player()
	_update_state(current_state, delta)
	move_and_slide()


func _find_player() -> void:
	if player != null and is_instance_valid(player):
		return
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			var p = tree.get_first_node_in_group("player")
			if p and p is Node2D:
				player = p as Node2D


## Returns the top Y position of the camera viewport or upper world bound
func _get_camera_top_limit() -> float:
	if is_inside_tree():
		var viewport = get_viewport()
		if viewport:
			var cam = viewport.get_camera_2d()
			if cam != null:
				var half_h = (viewport.get_visible_rect().size.y * 0.5) / cam.zoom.y
				return cam.global_position.y - half_h + camera_bound_margin_y
	if player != null and is_instance_valid(player):
		return player.global_position.y - 120.0
	return global_position.y - 100.0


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
			_has_spawned_projectile = false
			current_attack_option = null
			if hit_box:
				hit_box.set_active(false)
		State.HIT:
			is_hit_stunned = false
			hit_stun_timer = 0.0
	
	current_state = new_state
	_state_timer = 0.0
	
	# Enter logic
	match current_state:
		State.IDLE:
			idle_timer = randf_range(idle_time_min, idle_time_max)
			velocity = Vector2.ZERO
			if enemysprite and enemysprite.animation != "Flight":
				enemysprite.play("Flight")
		
		State.WANDER:
			wander_timer = randf_range(wander_time_min, wander_time_max)
			var angle = randf() * TAU
			_wander_target_dir = Vector2.from_angle(angle)
			if _wander_target_dir.y < 0.0 and global_position.y < _get_camera_top_limit():
				_wander_target_dir.y = absf(_wander_target_dir.y) # Don't wander up off-screen
			_update_facing(1 if _wander_target_dir.x > 0 else -1)
			if enemysprite and enemysprite.animation != "Flight":
				enemysprite.play("Flight")
		
		State.DETECT:
			detect_timer = detect_time
			velocity = Vector2.ZERO
			if enemysprite and enemysprite.animation != "Flight":
				enemysprite.play("Flight")
		
		State.CHASE:
			if enemysprite and enemysprite.animation != "Flight":
				enemysprite.play("Flight")
		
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
			_death_anim_done = false
			if hit_box:
				hit_box.set_active(false)
			if hurt_box:
				hurt_box.set_active(false)
			if player != null and is_instance_valid(player):
				add_collision_exception_with(player)
			if not fall_on_death:
				velocity = Vector2.ZERO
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
	var hover = sin(_hover_time * 3.5) * 12.0
	velocity = Vector2(move_toward(velocity.x, 0.0, 200.0 * delta), hover)
	
	if _can_see_player():
		change_state(State.DETECT)
		return
	
	idle_timer -= delta
	if idle_timer <= 0.0:
		change_state(State.WANDER)


func _process_wander(delta: float) -> void:
	var top_limit = _get_camera_top_limit()
	if global_position.y < top_limit:
		_wander_target_dir.y = absf(_wander_target_dir.y) # Push downward away from ceiling
	
	var hover = sin(_hover_time * 3.5) * 8.0
	velocity = (_wander_target_dir * wander_speed) + Vector2(0, hover)
	
	if _can_see_player():
		change_state(State.DETECT)
		return
	
	wander_timer -= delta
	if wander_timer <= 0.0:
		change_state(State.IDLE)


func _process_detect(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
	if player != null and is_instance_valid(player):
		_update_facing(1 if player.global_position.x > global_position.x else -1)
	
	detect_timer -= delta
	if detect_timer <= 0.0:
		change_state(State.CHASE)


func _process_chase(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.get("IsDead") == true:
		change_state(State.IDLE)
		return
	
	var to_player = player.global_position - global_position
	var dist = to_player.length()
	
	_update_facing(1 if to_player.x > 0 else -1)
	
	if variant == Variant.MELEE:
		# Melee Variant: Fly directly toward player and dash-attack when close
		if dist <= attack_range and attack_cooldown_timer <= 0.0:
			change_state(State.ATTACK)
			return
		
		var dir = to_player.normalized()
		var hover = sin(_hover_time * 4.0) * 14.0
		velocity = (dir * fly_speed) + Vector2(0, hover)
	else:
		# Projectile Variant: Maintain comfortable standoff distance and shoot
		if dist <= shoot_range_max and dist >= shoot_range_min and attack_cooldown_timer <= 0.0:
			change_state(State.ATTACK)
			return
		
		var hover = sin(_hover_time * 3.5) * 12.0
		if dist < shoot_range_min:
			# Back away if player gets too close
			var away_dir = -to_player.normalized()
			velocity = (away_dir * fly_speed * 0.8) + Vector2(0, hover)
		elif dist > shoot_range_max:
			# Close in to shooting range
			var towards_dir = to_player.normalized()
			velocity = (towards_dir * fly_speed) + Vector2(0, hover)
		else:
			velocity = Vector2(0, hover)


func _process_attack(delta: float) -> void:
	if variant == Variant.MELEE:
		# Melee dash: frames 4-7 dash forward
		if enemysprite and enemysprite.frame >= 4 and enemysprite.frame <= 7:
			velocity = _dash_direction * dash_speed
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
		_update_attack_hitbox()
	else:
		# Projectile variant: hover in place during attack
		velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)


func _process_hit(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
	hit_stun_timer -= delta
	if hit_stun_timer <= 0.0:
		change_state(State.CHASE if _can_see_player() else State.IDLE)


func _check_safety_caps() -> void:
	match current_state:
		State.HIT:
			if _state_timer > max_hit_time:
				push_warning("[%s FSM Safety] Hit state exceeded max duration." % name)
				change_state(State.CHASE if _can_see_player() else State.IDLE)
		State.ATTACK:
			if _state_timer > max_attack_time:
				push_warning("[%s FSM Safety] Attack state exceeded max duration." % name)
				change_state(State.CHASE if _can_see_player() else State.IDLE)
		State.DETECT:
			if _state_timer > max_detect_time:
				change_state(State.CHASE)


func _can_see_player() -> bool:
	if player == null or not is_instance_valid(player) or player.get("IsDead") == true:
		return false
	var dist = global_position.distance_to(player.global_position)
	return dist < 180.0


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
	if muzzle:
		muzzle.position.x = abs(muzzle.position.x) * facing


# ============================================================
# ATTACK & HITBOX WINDOWS
# ============================================================

func _start_attack() -> void:
	is_attacking = true
	_has_hit_current_swing = false
	_has_spawned_projectile = false
	if hit_box:
		hit_box.set_active(false)
	
	var dist: float = global_position.distance_to(player.global_position) if player and is_instance_valid(player) else 0.0
	var opt: AttackOption = AttackPicker.pick(attack_options, last_attack_name, attack_repeat_count, dist, max_attack_repeats)
	current_attack_option = opt
	
	var anim: String = "Attack" if variant == Variant.MELEE else "Attack3"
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
	
	# Compute dash aim direction on attack start
	if player != null and is_instance_valid(player):
		_dash_direction = (player.global_position - global_position).normalized()
	else:
		_dash_direction = Vector2(facing, 0)
	
	if enemysprite and enemysprite.sprite_frames.has_animation(anim):
		enemysprite.play(anim)
	elif enemysprite and enemysprite.sprite_frames.has_animation("Attack"):
		enemysprite.play("Attack")
	
	if variant == Variant.MELEE:
		_update_attack_hitbox()


func _get_active_frames_for_anim(anim: String) -> Vector2i:
	if current_attack_option != null and current_attack_option.animation_name == anim:
		return Vector2i(current_attack_option.active_start, current_attack_option.active_end)
	for opt in attack_options:
		if opt != null and opt.animation_name == anim:
			return Vector2i(opt.active_start, opt.active_end)
	return Vector2i(4, 7)


func _update_attack_hitbox() -> void:
	if variant != Variant.MELEE or hit_box == null or not is_instance_valid(hit_box):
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
	if variant == Variant.MELEE:
		_update_attack_hitbox()
	elif variant == Variant.PROJECTILE:
		# Projectile release exactly at frame 3 of Attack3
		if enemysprite and enemysprite.animation == "Attack3" and enemysprite.frame == 3:
			_spawn_projectile()


func _spawn_projectile() -> void:
	if _has_spawned_projectile or IsDead or current_state != State.ATTACK:
		return
	_has_spawned_projectile = true
	
	var tree = get_tree()
	if tree == null:
		return
	var scene_root = tree.current_scene
	if scene_root == null:
		return
	
	var spawn_pos = muzzle.global_position if muzzle != null else global_position + Vector2(16 * facing, 0)
	var shoot_dir = (player.global_position - spawn_pos).normalized() if (player != null and is_instance_valid(player)) else Vector2(facing, 0)
	
	# Check line of sight from eye center to muzzle and from muzzle to target
	var space_state = get_world_2d().direct_space_state
	if space_state != null:
		var q_muzzle = PhysicsRayQueryParameters2D.create(global_position, spawn_pos, 1)
		q_muzzle.exclude = [get_rid()]
		var res_muzzle = space_state.intersect_ray(q_muzzle)
		if not res_muzzle.is_empty():
			# Muzzle sits inside or is blocked by terrain
			return
		
		if player != null and is_instance_valid(player):
			var q_target = PhysicsRayQueryParameters2D.create(spawn_pos, player.global_position, 1)
			q_target.exclude = [get_rid()]
			var res_target = space_state.intersect_ray(q_target)
			if not res_target.is_empty():
				var hit_col = res_target.get("collider")
				if hit_col != player and (hit_col == null or not hit_col.is_in_group("player")):
					# Line of sight to target blocked by terrain
					return
	
	var proj = PROJECTILE_SCENE.instantiate() as Node2D
	if proj == null:
		return
	
	proj.global_position = spawn_pos
	scene_root.add_child(proj)
	if proj.has_method("setup"):
		proj.setup(spawn_pos, shoot_dir, attack_damage, self)
	elif proj.has_method("launch"):
		proj.launch(shoot_dir, 160.0, attack_damage, self)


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
	print("FlyingEye hit for ", damage, " damage. Health: ", health, "/", max_health)
	
	var tree = get_tree()
	if tree:
		CombatEffects.spawn_blood(tree, hit_pos, hit_dir, damage)
	if enemysprite:
		if (variant == Variant.PROJECTILE or tier == Tier.FODDER) and _original_material is ShaderMaterial:
			enemysprite.material = _original_material
			var sm = _original_material as ShaderMaterial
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
		kb_x = -float(facing)
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-60.0, hit_dir.y * knockback_force))


func die() -> void:
	if IsDead or current_state == State.DEAD:
		return
	
	IsDead = true
	change_state(State.DEAD)
	print("FlyingEye Died")
	
	died.emit(heal_amount, global_position)
	if last_damage_source_team == 0 or last_damage_source_team == -1:
		CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count, custom_heal_per_orb)
	
	if enemysprite:
		if variant == Variant.PROJECTILE and _original_material != null:
			enemysprite.material = _original_material
			if _original_material is ShaderMaterial:
				(_original_material as ShaderMaterial).set_shader_parameter("flash_modifier", 0.0)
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
		if not fall_on_death or is_on_floor():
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
		if variant == Variant.PROJECTILE and _original_material != null:
			enemysprite.material = _original_material
		if current_state == State.HIT and hit_stun_timer <= 0.0 and not IsDead:
			change_state(State.CHASE if _can_see_player() else State.IDLE)
	elif anim in ["Attack", "Attack2", "Attack3"] or (current_attack_option != null and anim == current_attack_option.animation_name):
		if current_state == State.ATTACK:
			is_attacking = false
			_has_hit_current_swing = false
			_has_spawned_projectile = false
			if hit_box:
				hit_box.set_active(false)
			if not IsDead:
				change_state(State.CHASE if _can_see_player() else State.IDLE)
