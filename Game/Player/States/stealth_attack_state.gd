class_name PlayerStealthAttackState
extends PlayerState

@export var stealth_attack_duration: float = 0.50
@export var damage_multiplier: float = 3.0

var _timer: float = 0.0

func enter() -> void:
	_timer = 0.0
	player.velocity = Vector2.ZERO
	
	if player.animated_sprite:
		if player.animated_sprite.sprite_frames and player.animated_sprite.sprite_frames.has_animation("StealthAttack"):
			player.animated_sprite.play("StealthAttack")
		else:
			player.animated_sprite.play("Attack")
		
	# Find the unaware enemy targeted
	var target: Node2D = player.get_stealth_target()
	if target and is_instance_valid(target):
		var wpn: WeaponData = player.current_weapon
		var stats: PlayerStats = player.get("player_stats")
		var atk_mult: float = player.get_effective_attack_multiplier() if player.has_method("get_effective_attack_multiplier") else 1.0
		var dmg: float = DamagePipeline.calculate_damage(wpn, AttackData.AttackType.STEALTH, stats, atk_mult)
		
		var attack := AttackData.new()
		attack.attack_type = AttackData.AttackType.STEALTH
		attack.damage = dmg
		attack.stagger_duration = 1.2
		attack.knockback_force = 40.0
		attack.is_parryable = false
		attack.attacker = player
		
		if "hurtbox_component" in target:
			var hurtbox = target.hurtbox_component
			if hurtbox and hurtbox is HurtboxComponent:
				hurtbox.receive_hit(attack)

func physics_update(delta: float) -> void:
	_timer += delta
	player.velocity = Vector2.ZERO
	player.move_and_slide()
	
	if _timer >= stealth_attack_duration:
		if Input.is_action_pressed("crouch"):
			state_machine.change_state("Crouch")
		else:
			state_machine.change_state("Idle")
