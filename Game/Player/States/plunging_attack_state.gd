class_name PlayerPlungingAttackState
extends PlayerState

@export var plunge_fall_speed: float = 520.0
@export var damage_multiplier: float = 2.2
@export var impact_recovery_time: float = 0.25

var _has_landed: bool = false
var _recovery_timer: float = 0.0

func enter() -> void:
	_has_landed = false
	_recovery_timer = 0.0
	
	# Plunging thrust: rapid downward physics velocity
	player.velocity.x = 0.0
	player.velocity.y = plunge_fall_speed
	
	if player.animated_sprite:
		if player.animated_sprite.sprite_frames and player.animated_sprite.sprite_frames.has_animation("PlungingAttack"):
			player.animated_sprite.play("PlungingAttack")
		else:
			player.animated_sprite.play("Fall")
		
	_setup_plunge_hitbox()

func exit() -> void:
	_disable_plunge_hitbox()

func _setup_plunge_hitbox() -> void:
	if player.melee_hitbox:
		var wpn: WeaponData = player.current_weapon
		var stats: PlayerStats = player.get("player_stats")
		var atk_mult: float = player.get_effective_attack_multiplier() if player.has_method("get_effective_attack_multiplier") else 1.0
		var dmg: float = DamagePipeline.calculate_damage(wpn, AttackData.AttackType.PLUNGING, stats, atk_mult)
		
		var data := AttackData.new()
		data.attack_type = AttackData.AttackType.PLUNGING
		data.damage = dmg
		data.stagger_duration = 0.9
		data.knockback_force = 180.0
		data.is_parryable = true
		data.attacker = player
		player.melee_hitbox.attack_data = data
		player.melee_hitbox.set_active(true)

func _disable_plunge_hitbox() -> void:
	if player.melee_hitbox:
		player.melee_hitbox.set_active(false)

func physics_update(delta: float) -> void:
	if not _has_landed:
		player.velocity.x = 0.0
		player.velocity.y = plunge_fall_speed
		player.move_and_slide()
		
		# Landed on floor or hit obstacle
		if player.is_on_floor():
			_has_landed = true
			_disable_plunge_hitbox()
			player.velocity = Vector2.ZERO
	else:
		_recovery_timer += delta
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		
		if _recovery_timer >= impact_recovery_time:
			state_machine.change_state("Idle")
