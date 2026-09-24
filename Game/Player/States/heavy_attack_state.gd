class_name PlayerHeavyAttackState
extends PlayerState

@export var heavy_duration: float = 0.62
@export var hitbox_start: float = 0.22
@export var hitbox_end: float = 0.42

var _timer: float = 0.0
var _hitbox_active: bool = false

func enter() -> void:
	if player.stamina_component and not player.stamina_component.consume_stamina(25.0):
		state_machine.change_state("Idle")
		return
		
	_timer = 0.0
	_hitbox_active = false
	
	# Small forward windup step
	player.velocity.x = player.facing_direction * 25.0
	
	if player.animated_sprite:
		if player.animated_sprite.sprite_frames and player.animated_sprite.sprite_frames.has_animation("HeavyAttack"):
			player.animated_sprite.play("HeavyAttack")
		else:
			player.animated_sprite.play("Attack")
		
	_setup_heavy_hitbox()

func exit() -> void:
	_disable_hitbox()

func _setup_heavy_hitbox() -> void:
	if player.melee_hitbox:
		var wpn: WeaponData = player.current_weapon
		var stats: PlayerStats = player.get("player_stats")
		var atk_mult: float = player.get_effective_attack_multiplier() if player.has_method("get_effective_attack_multiplier") else 1.0
		var dmg: float = DamagePipeline.calculate_damage(wpn, AttackData.AttackType.HEAVY, stats, atk_mult)
		var base_stagger: float = wpn.get_effective_stagger() if wpn else 0.4
		
		var data := AttackData.new()
		data.attack_type = AttackData.AttackType.HEAVY
		data.damage = dmg
		data.stagger_duration = base_stagger * 2.2
		data.knockback_force = 220.0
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
	
	# Decelerate
	player.velocity.x = move_toward(player.velocity.x, 0.0, player.ground_friction * delta)
	if not player.is_on_floor():
		player.velocity.y += player.gravity * delta
	player.move_and_slide()
	
	# Active hitbox timing
	if _timer >= hitbox_start and _timer <= hitbox_end and not _hitbox_active:
		_hitbox_active = true
		if player.melee_hitbox:
			player.melee_hitbox.set_active(true)
	elif _timer > hitbox_end and _hitbox_active:
		_disable_hitbox()
		
	if _timer >= heavy_duration:
		_disable_hitbox()
		if player.is_on_floor():
			state_machine.change_state("Idle")
		else:
			state_machine.change_state("Fall")
