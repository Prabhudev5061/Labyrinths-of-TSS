class_name Skeleton
extends CharacterBody2D

signal damaged(amount: int, hit_position: Vector2, hit_direction: Vector2)
signal died(heal_amount: int, death_position: Vector2)

@onready var enemysprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hit_box: HitBox = $HitBox
@onready var hurt_box: HurtBox = $HurtBox
@onready var hit_box_collision: CollisionShape2D = $HitBox/CollisionShape2D
@onready var hurt_box_collision: CollisionShape2D = $HurtBox/CollisionShape2D
@onready var front_ray: RayCast2D = get_node_or_null("FrontRay")
@onready var back_ray: RayCast2D = get_node_or_null("BackRay")

# Movement & Gravity
@export_group("Movement & Physics")
@export var speed: float = 60.0
@export var gravity: float = 900.0
@export var attack_range: float = 38.0
@export var attack_cooldown: float = 1.0

# Player Detection (RayCast2D)
@export_group("Player Detection (RayCast2D)")
@export var front_detection_range: float = 250.0
@export var back_detection_range: float = 100.0
@export var lose_target_time: float = 1.5
@export var debug_draw_rays: bool = false

# Combat & Health
@export_group("Combat & Health")
@export var max_health: int = 40
@export var health: int = 40
@export var attack_damage: int = 15
@export var heal_amount: int = 10
@export var orb_count: int = 5
@export var custom_heal_per_orb: int = 0

# Attack Active Frame Windows (0-based inclusive: start, end)
@export_group("Attack Active Frames")
@export var attack_active_frames: Vector2i = Vector2i(4, 7)
@export var attack2_active_frames: Vector2i = Vector2i(4, 7)
@export var attack3_active_frames: Vector2i = Vector2i(3, 5)

# Hit Reaction & Feedback
@export_group("Hit Reaction & Feedback")
@export var hit_stun_duration: float = 0.28
@export var knockback_force: float = 140.0
@export var blink_duration: float = 0.3

var IsDead: bool = false
var is_hit_stunned: bool = false
var hit_stun_timer: float = 0.0
var is_attacking: bool = false
var _has_hit_current_swing: bool = false
var attack_cooldown_timer: float = 0.0
var facing: int = 1 # 1 = right, -1 = left
var player: Node2D = null

var is_chasing: bool = false
var lose_target_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	if get_parent():
		get_parent().add_to_group("enemy")
	
	health = max_health
	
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


func _exit_tree() -> void:
	if hit_box and is_instance_valid(hit_box):
		hit_box.set_active(false)


func _setup_rays() -> void:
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
	
	_update_rays()


func _physics_process(delta: float) -> void:
	if IsDead:
		return
	
	_apply_gravity(delta)
	
	# Handle hit stun recovery: skip AI and input during hit stun
	if is_hit_stunned:
		hit_stun_timer -= delta
		if hit_stun_timer <= 0.0:
			is_hit_stunned = false
		
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		if hit_box:
			hit_box.set_active(false)
		move_and_slide()
		if debug_draw_rays:
			queue_redraw()
		return
	
	# Attack cooldown countdown
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
	
	_find_player()
	
	if is_attacking:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		move_and_slide()
		if debug_draw_rays:
			queue_redraw()
		return
	
	_process_ai_and_movement(delta)
	move_and_slide()
	
	if debug_draw_rays:
		queue_redraw()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta


func _find_player() -> void:
	if player != null and is_instance_valid(player):
		return
	var p = get_tree().get_first_node_in_group("player")
	if p and p is Node2D:
		player = p as Node2D
		return
	p = get_tree().root.find_child("Player", true, false)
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


func _process_ai_and_movement(delta: float) -> void:
	if player != null and (not is_instance_valid(player) or player.get("IsDead") == true):
		player = null
		is_chasing = false
		lose_target_timer = 0.0
	
	var see_front = false
	var see_back = false
	
	if front_ray:
		front_ray.force_raycast_update()
		if front_ray.is_colliding():
			var col = front_ray.get_collider()
			if _is_player_collider(col):
				see_front = true
				if player == null and col is Node2D:
					player = col as Node2D
	
	if back_ray:
		back_ray.force_raycast_update()
		if back_ray.is_colliding():
			var col = back_ray.get_collider()
			if _is_player_collider(col):
				see_back = true
				if player == null and col is Node2D:
					player = col as Node2D
	
	# Ray detection triggers
	if see_front:
		is_chasing = true
		lose_target_timer = lose_target_time
	elif see_back:
		is_chasing = true
		lose_target_timer = lose_target_time
		# Player detected behind: turn around immediately to face the player
		_update_facing(-facing)
	elif is_chasing:
		# Memory window countdown when line of sight is temporarily lost
		lose_target_timer -= delta
		if lose_target_timer <= 0.0:
			is_chasing = false
	
	# Chase & attack behavior
	if is_chasing and player != null and is_instance_valid(player):
		var to_player = player.global_position - global_position
		var dist_total = to_player.length()
		
		# Turn toward player
		if to_player.x > 5.0:
			_update_facing(1)
		elif to_player.x < -5.0:
			_update_facing(-1)
		
		# Within melee attack range: initiate attack if cooldown ready
		if dist_total <= attack_range and attack_cooldown_timer <= 0.0:
			_start_attack()
			return
		
		# Walk toward player
		if dist_total > (attack_range * 0.7):
			velocity.x = facing * speed
			if enemysprite and enemysprite.animation != "Walk":
				enemysprite.play("Walk")
		else:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if enemysprite and enemysprite.animation != "Idle":
				enemysprite.play("Idle")
	else:
		# Idle / lost target
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		if enemysprite and enemysprite.animation != "Idle":
			enemysprite.play("Idle")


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
	
	_update_rays()


func _update_rays() -> void:
	if front_ray:
		front_ray.target_position = Vector2(front_detection_range * facing, 0)
	if back_ray:
		back_ray.target_position = Vector2(-back_detection_range * facing, 0)


func _start_attack() -> void:
	is_attacking = true
	_has_hit_current_swing = false
	attack_cooldown_timer = attack_cooldown
	if hit_box:
		hit_box.set_active(false)
	
	# Select an attack variation
	var atk_anims = ["Attack", "Attack2", "Attack3"]
	var anim = atk_anims[randi() % atk_anims.size()]
	if enemysprite and enemysprite.sprite_frames.has_animation(anim):
		enemysprite.play(anim)
	elif enemysprite and enemysprite.sprite_frames.has_animation("Attack"):
		enemysprite.play("Attack")
	
	_update_attack_hitbox()


func _get_active_frames_for_anim(anim: String) -> Vector2i:
	match anim:
		"Attack":
			return attack_active_frames
		"Attack2":
			return attack2_active_frames
		"Attack3":
			return attack3_active_frames
		_:
			return Vector2i(-1, -1)


func _update_attack_hitbox() -> void:
	if hit_box == null or not is_instance_valid(hit_box):
		return
	
	if not is_attacking or IsDead or is_hit_stunned or enemysprite == null:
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
	if anim not in ["Attack", "Attack2", "Attack3"]:
		is_attacking = false
		_has_hit_current_swing = false
		if hit_box:
			hit_box.set_active(false)


func _on_hit_box_hit_landed(_target: Node) -> void:
	_has_hit_current_swing = true
	if hit_box:
		hit_box.set_active(false)


func take_damage(damage: int, hit_position: Vector2 = Vector2.INF, hit_direction: Vector2 = Vector2.ZERO) -> void:
	if IsDead:
		return
	
	var hit_pos = hit_position if hit_position != Vector2.INF else global_position
	var hit_dir = hit_direction
	if hit_dir == Vector2.ZERO:
		if player != null and is_instance_valid(player):
			hit_dir = (global_position - player.global_position).normalized()
		else:
			hit_dir = Vector2(-facing, 0).normalized()
	
	health = maxi(0, health - damage)
	print("Skeleton hit for ", damage, " damage. Health: ", health, "/", max_health)
	
	# Centralized blood particle splatter and sprite white flash
	CombatEffects.spawn_blood(get_tree(), hit_pos, hit_dir, damage)
	if enemysprite:
		CombatEffects.blink_sprite(enemysprite, blink_duration)
	
	damaged.emit(damage, hit_pos, hit_dir)
	
	if health <= 0:
		die()
		return
	
	# Interrupt attack and apply physical stagger
	is_attacking = false
	_has_hit_current_swing = false
	if hit_box:
		hit_box.set_active(false)
	
	is_hit_stunned = true
	hit_stun_timer = hit_stun_duration
	
	# Play Hit animation
	if enemysprite and enemysprite.sprite_frames.has_animation("Hit"):
		enemysprite.play("Hit")
	
	# Knockback impulse
	var kb_x = hit_dir.x
	if absf(kb_x) < 0.1:
		kb_x = 1.0 if (player != null and player.global_position.x < global_position.x) else -1.0
	velocity = Vector2(signf(kb_x) * knockback_force, minf(-80.0, hit_dir.y * knockback_force))


func die() -> void:
	if IsDead:
		return
	
	IsDead = true
	is_hit_stunned = false
	is_attacking = false
	_has_hit_current_swing = false
	is_chasing = false
	hit_stun_timer = 0.0
	lose_target_timer = 0.0
	
	print("Skeleton Died")
	
	velocity = Vector2.ZERO
	
	if hit_box:
		hit_box.set_active(false)
	if hurt_box:
		hurt_box.set_active(false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	# Emit died signal and spawn heal orbs flying toward player
	died.emit(heal_amount, global_position)
	CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count, custom_heal_per_orb)
	
	if enemysprite:
		if enemysprite.sprite_frames.has_animation("Death"):
			enemysprite.play("Death")
		else:
			queue_free()
	else:
		queue_free()


func _on_animation_finished() -> void:
	if not enemysprite:
		return
	
	var anim = enemysprite.animation
	if anim == "Death":
		queue_free()
	elif anim == "Hit":
		# Hit animation completed, return to idle if stun expired
		if not is_hit_stunned and not IsDead:
			enemysprite.play("Idle")
	elif anim in ["Attack", "Attack2", "Attack3"]:
		is_attacking = false
		_has_hit_current_swing = false
		if hit_box:
			hit_box.set_active(false)
		if not IsDead:
			enemysprite.play("Idle")


func _draw() -> void:
	if not debug_draw_rays:
		return
	if front_ray:
		var f_col = Color.RED if front_ray.is_colliding() else Color.GREEN
		draw_line(front_ray.position, front_ray.position + front_ray.target_position, f_col, 2.0)
	if back_ray:
		var b_col = Color.ORANGE if back_ray.is_colliding() else Color.CYAN
		draw_line(back_ray.position, back_ray.position + back_ray.target_position, b_col, 2.0)
