class_name EnemyBase
extends CharacterBody2D

signal awareness_changed(new_awareness: Awareness)
signal staggered(duration: float)
signal enemy_died(enemy: EnemyBase)

enum Awareness {
	UNAWARE,
	SUSPICIOUS,
	ALERT,
	COMBAT,
}

@export_group("Enemy Stats")
@export var enemy_name: String = "VDIT Sentry"
@export var max_health: float = 60.0
@export var move_speed: float = 60.0
@export var vision_range: float = 180.0
@export var vision_fov_degrees: float = 120.0
@export var attack_range: float = 38.0
@export var attack_cooldown: float = 1.8
@export var loot_table: LootTable = preload("res://Data/Loot/boss_loot_table.tres")
@export var can_shoot_magic: bool = false
@export var initial_facing_direction: float = -1.0

var current_awareness: Awareness = Awareness.UNAWARE
var facing_direction: float = -1.0
var detection_meter: float = 0.0 # 0.0 to 1.0
var is_staggered: bool = false
var stagger_timer: float = 0.0
var attack_timer: float = 0.0
var target_player: Player = null

@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_component: HurtboxComponent = $HurtboxComponent
@onready var melee_hitbox: HitboxComponent = $MeleeHitbox
@onready var vision_raycast: RayCast2D = $VisionRayCast

var magic_projectile_scene: PackedScene = preload("res://Game/Combat/magic_projectile.tscn")

func _ready() -> void:
	add_to_group("enemies")
	facing_direction = initial_facing_direction
	_update_facing()
	
	if health_component:
		health_component.max_health = max_health
		health_component.current_health = max_health
		health_component.died.connect(_on_died)
		
	if hurtbox_component:
		hurtbox_component.health_component = health_component
		hurtbox_component.hit_received.connect(_on_hit_received)
		hurtbox_component.attack_parried.connect(_on_attack_parried)
		
	_setup_melee_hitbox()

func _setup_melee_hitbox() -> void:
	if melee_hitbox:
		var attack := AttackData.new()
		attack.attack_type = AttackData.AttackType.NORMAL
		attack.damage = 18.0
		attack.is_parryable = true
		attack.stagger_duration = 0.6
		attack.attacker = self
		melee_hitbox.attack_data = attack
		melee_hitbox.set_active(false)

func is_unaware() -> bool:
	return current_awareness == Awareness.UNAWARE

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += 850.0 * delta
		
	if is_staggered:
		stagger_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		move_and_slide()
		if stagger_timer <= 0.0:
			is_staggered = false
		return
		
	if attack_timer > 0.0:
		attack_timer -= delta
		
	_update_stealth_and_vision(delta)
	_update_combat_ai(delta)
	move_and_slide()

func _update_stealth_and_vision(delta: float) -> void:
	if target_player == null or not is_instance_valid(target_player):
		var players := get_tree().get_nodes_in_group("player")
		if players.is_empty():
			return
		target_player = players[0] as Player
		if target_player == null or not is_instance_valid(target_player):
			return
		
	var player: Player = target_player
	var detection_rate: float = 0.0
	
	if player.stealth_component:
		detection_rate = player.stealth_component.calculate_detection_factor(self, player, vision_range, vision_fov_degrees)
	else:
		var dist := global_position.distance_to(player.global_position)
		if dist <= vision_range:
			detection_rate = clamp(1.0 - (dist / vision_range), 0.1, 1.0)
			
	if detection_rate > 0.05:
		detection_meter = min(1.0, detection_meter + (detection_rate * 1.5 * delta))
	else:
		detection_meter = max(0.0, detection_meter - (0.5 * delta))
		
	# Update awareness levels
	var prev_awareness: Awareness = current_awareness
	if detection_meter >= 0.85:
		current_awareness = Awareness.COMBAT
	elif detection_meter >= 0.50:
		current_awareness = Awareness.ALERT
	elif detection_meter >= 0.20:
		current_awareness = Awareness.SUSPICIOUS
	else:
		current_awareness = Awareness.UNAWARE
		
	if prev_awareness != current_awareness:
		awareness_changed.emit(current_awareness)
		queue_redraw()

func _update_combat_ai(delta: float) -> void:
	if target_player == null or not is_instance_valid(target_player):
		return
		
	if current_awareness == Awareness.COMBAT:
		var to_player := target_player.global_position - global_position
		var dist: float = abs(to_player.x)
		
		# Face the player
		if to_player.x != 0:
			var new_facing: float = sign(to_player.x)
			if new_facing != facing_direction:
				facing_direction = new_facing
				_update_facing()
			
		if dist > attack_range:
			velocity.x = facing_direction * move_speed
		else:
			velocity.x = 0.0
			if attack_timer <= 0.0:
				_perform_attack()
	else:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)

func _update_facing() -> void:
	if melee_hitbox:
		melee_hitbox.position.x = facing_direction * 24.0
	if vision_raycast:
		vision_raycast.target_position.x = facing_direction * vision_range
	if has_node("Sprite2D"):
		var spr: Sprite2D = $Sprite2D
		spr.flip_h = (facing_direction < 0)
	elif has_node("AnimatedSprite2D"):
		var aspr: AnimatedSprite2D = $AnimatedSprite2D
		aspr.flip_h = (facing_direction < 0)
	queue_redraw()

func _perform_attack() -> void:
	attack_timer = attack_cooldown
	
	if can_shoot_magic:
		# Cast magic projectile that player can reflect with parry
		var proj := magic_projectile_scene.instantiate() as MagicProjectile
		var spawn_pos := global_position + Vector2(facing_direction * 18.0, -4.0)
		proj.setup(spawn_pos, Vector2(facing_direction, 0.0), self)
		get_parent().add_child(proj)
	else:
		# Melee strike
		if melee_hitbox:
			melee_hitbox.set_active(true)
			var timer := get_tree().create_timer(0.25)
			timer.timeout.connect(func(): if melee_hitbox: melee_hitbox.set_active(false))

func _on_attack_parried(_attack: AttackData) -> void:
	# Successfully parried by player! Melee enemy enters staggered state
	is_staggered = true
	stagger_timer = 1.0 # 1 second stagger window for player counterattack
	velocity.x = -facing_direction * 80.0 # Knockback away from parry
	if melee_hitbox:
		melee_hitbox.set_active(false)
	staggered.emit(stagger_timer)

func _on_hit_received(_attack: AttackData, _damage: float) -> void:
	# If was unaware, alert immediately
	current_awareness = Awareness.COMBAT
	detection_meter = 1.0
	awareness_changed.emit(current_awareness)

func _on_died() -> void:
	enemy_died.emit(self)
	
	# Drop boss armor / loot
	if loot_table and target_player:
		var drop := loot_table.roll_armor_drop()
		if drop:
			target_player.equip_armor(drop)
		target_player.add_xp(loot_table.xp_reward)
		
	queue_free()

func _draw() -> void:
	if has_node("Sprite2D"):
		var spr: Sprite2D = $Sprite2D
		spr.flip_h = (facing_direction < 0)
		_draw_awareness_icon()
		return
	elif has_node("AnimatedSprite2D"):
		var aspr: AnimatedSprite2D = $AnimatedSprite2D
		aspr.flip_h = (facing_direction < 0)
		_draw_awareness_icon()
		return

	# Draw body placeholder
	var body_color := Color(0.85, 0.25, 0.25) if not is_staggered else Color(0.9, 0.8, 0.2)
	draw_rect(Rect2(-10, -20, 20, 28), body_color)
	# Draw eye facing
	draw_circle(Vector2(facing_direction * 6.0, -14.0), 3.0, Color.WHITE)
	draw_circle(Vector2(facing_direction * 7.0, -14.0), 1.5, Color.BLACK)
	_draw_awareness_icon()

func _draw_awareness_icon() -> void:
	
	# Draw awareness status icon above head
	match current_awareness:
		Awareness.UNAWARE:
			pass
		Awareness.SUSPICIOUS:
			draw_circle(Vector2(0, -28), 3.0, Color.YELLOW)
		Awareness.ALERT:
			draw_circle(Vector2(0, -28), 4.0, Color.ORANGE)
		Awareness.COMBAT:
			draw_circle(Vector2(0, -28), 5.0, Color.RED)
