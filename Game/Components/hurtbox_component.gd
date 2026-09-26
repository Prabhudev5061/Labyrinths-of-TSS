class_name HurtboxComponent
extends Area2D

signal hit_received(attack_data: AttackData, damage_dealt: float)
signal attack_blocked(attack_data: AttackData, mitigated_damage: float)
signal attack_parried(attack_data: AttackData)
signal attack_dodged(attack_data: AttackData)

@export var health_component: HealthComponent = null
@export var invulnerability_component: InvulnerabilityComponent = null
@export var parry_component: ParryComponent = null

# Callback functions or variables on the parent entity
var is_blocking_callback: Callable = Callable()
var get_defense_callback: Callable = Callable()
var get_block_reduction_callback: Callable = Callable()
var get_resistance_callback: Callable = Callable()

func _ready() -> void:
	monitoring = true
	monitorable = true
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	if not area is HitboxComponent:
		return
	
	var hitbox := area as HitboxComponent
	var attack := hitbox.attack_data
	if attack == null:
		return
	
	receive_hit(attack, hitbox)

func take_hit(attack: AttackData, hitbox: HitboxComponent = null) -> bool:
	return receive_hit(attack, hitbox)

func receive_hit(attack: AttackData, hitbox: HitboxComponent = null) -> bool:
	# 0. Death check (cannot hit dead target)
	if health_component and not health_component.is_alive():
		return false

	# 1. Invulnerability check (Roll i-frames, etc.)
	if invulnerability_component and invulnerability_component.is_invulnerable():
		attack_dodged.emit(attack)
		return false
	
	# 2. Parry window check
	if parry_component and parry_component.is_parry_active():
		if attack.is_parryable:
			parry_component.notify_parry(attack, attack.attacker)
			attack_parried.emit(attack)
			return false
	
	# 3. Block check
	var is_blocking: bool = false
	if is_blocking_callback.is_valid():
		is_blocking = is_blocking_callback.call()
		
	var incoming_damage: float = attack.damage
	
	# Apply resistance modifier if available (+10% resistance reduces damage by 10%)
	if get_resistance_callback.is_valid():
		var res_mult: float = float(get_resistance_callback.call())
		if res_mult > 0.0:
			var damage_factor: float = max(0.1, 1.0 - (res_mult - 1.0))
			incoming_damage *= damage_factor
	
	if is_blocking:
		var reduction: float = 0.70
		if get_block_reduction_callback.is_valid():
			reduction = get_block_reduction_callback.call()
		var blocked_damage: float = incoming_damage * (1.0 - reduction)
		attack_blocked.emit(attack, incoming_damage - blocked_damage)
		incoming_damage = blocked_damage
	else:
		# Apply armor defense if available
		if get_defense_callback.is_valid():
			var defense: float = get_defense_callback.call()
			incoming_damage = max(1.0, incoming_damage - (defense * 0.4))
	
	var dealt: float = 0.0
	if health_component:
		dealt = health_component.take_damage(incoming_damage, attack.attacker)
	
	hit_received.emit(attack, dealt)
	
	if hitbox:
		hitbox.report_hit(self, attack)
		
	return true
