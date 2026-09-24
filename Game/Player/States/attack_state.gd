class_name PlayerAttackState
extends PlayerState

@export var attack_duration: float = 0.35
@export var hitbox_start: float = 0.08
@export var hitbox_end: float = 0.24

var _timer: float = 0.0
var _hitbox_active: bool = false
var _combo_queued: bool = false
var _combo_count: int = 0

func enter() -> void:
	_timer = 0.0
	_hitbox_active = false
	_combo_queued = false
	
	# Forward lunge impulse
	player.velocity.x = player.facing_direction * 45.0
	
	if player.animated_sprite:
		if _combo_count % 2 == 1 and player.animated_sprite.sprite_frames.has_animation("AttackCombo"):
			player.animated_sprite.play("AttackCombo")
		else:
			player.animated_sprite.play("Attack")
			
	_setup_hitbox(AttackData.AttackType.NORMAL)

func exit() -> void:
	_disable_hitbox()

func _setup_hitbox(attack_type: AttackData.AttackType) -> void:
	if player.melee_hitbox:
		var wpn: WeaponData = player.current_weapon
		var stats: PlayerStats = player.get("player_stats")
		var atk_mult: float = player.get_effective_attack_multiplier() if player.has_method("get_effective_attack_multiplier") else 1.0
		var dmg: float = DamagePipeline.calculate_damage(wpn, attack_type, stats, atk_mult)
		var data := AttackData.new()
		data.attack_type = attack_type
		data.damage = dmg
		data.stagger_duration = wpn.get_effective_stagger() if wpn else 0.4
		data.knockback_force = 120.0
		data.is_parryable = true
		data.attacker = player
		player.melee_hitbox.attack_data = data
		var range_mult: float = player.get_effective_range_multiplier() if player.has_method("get_effective_range_multiplier") else 1.0
		player.melee_hitbox.scale = Vector2.ONE * range_mult

func _disable_hitbox() -> void:
	if player.melee_hitbox:
		player.melee_hitbox.set_active(false)
	_hitbox_active = false

func physics_update(delta: float) -> void:
	_timer += delta
	var wpn: WeaponData = player.current_weapon
	var speed_mult: float = wpn.attack_speed if wpn else 1.0
	var scaled_duration: float = attack_duration / speed_mult
	var scaled_start: float = hitbox_start / speed_mult
	var scaled_end: float = hitbox_end / speed_mult
	
	# Decelerate lunge
	player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
	if not player.is_on_floor():
		player.velocity.y += player.gravity * delta
	player.move_and_slide()
	
	# Hitbox window
	if _timer >= scaled_start and _timer <= scaled_end and not _hitbox_active:
		_hitbox_active = true
		if player.melee_hitbox:
			player.melee_hitbox.set_active(true)
	elif _timer > scaled_end and _hitbox_active:
		_disable_hitbox()
		
	# Combo buffering
	if Input.is_action_just_pressed("attack"):
		_combo_queued = true
		
	if _timer >= scaled_duration:
		_disable_hitbox()
		if _combo_queued and _combo_count < 2:
			_combo_count += 1
			enter()
		else:
			_combo_count = 0
			if player.is_on_floor():
				state_machine.change_state("Idle")
			else:
				state_machine.change_state("Fall")
