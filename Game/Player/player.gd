class_name Player
extends CharacterBody2D

signal weapon_changed(new_weapon: WeaponData)
signal armor_changed(new_armor: ArmorData)
signal xp_changed(new_xp: int)
signal shield_toggled(has_shield: bool)
signal target_changed(target: Node2D)
signal stealth_changed(is_stealthed: bool)
signal checkpoint_reached(checkpoint_id: String)
signal boss_modifier_changed(modifier: BossModifier)

@export_group("Movement Parameters")
@export var move_speed: float = 140.0
@export var crouch_speed: float = 75.0
@export var acceleration: float = 900.0
@export var ground_friction: float = 1200.0
@export var jump_velocity: float = -320.0
@export var jump_cut_multiplier: float = 0.55
@export var gravity: float = 850.0
@export var fall_gravity_multiplier: float = 1.35
@export var max_fall_speed: float = 450.0
@export var coyote_time: float = 0.12
@export var air_acceleration: float = 650.0
@export var air_friction: float = 200.0

@export_group("Equipment & Loadout")
@export var equipped_melee_weapon: WeaponData = null
@export var equipped_ranged_weapon: WeaponData = null
@export var equipped_armor: ArmorData = null
@export var current_weapon: WeaponData = null
@export var current_armor: ArmorData = null
@export var has_shield_equipped: bool = true
@export var xp: int = 150

var facing_direction: float = 1.0
var is_blocking: bool = false
var available_weapons: Array[WeaponData] = []
var _weapon_index: int = 0

# Checkpoint tracking
var active_checkpoint_id: String = ""
var active_checkpoint_position: Vector2 = Vector2.ZERO

# Level-scoped temporary boss combat modifier (cleared on level transition/reset)
var active_boss_modifier: BossModifier = null

@onready var state_machine: PlayerStateMachine = $StateMachine
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var weapon_visual: Sprite2D = get_node_or_null("WeaponVisual")
@onready var stand_collision: CollisionShape2D = $StandCollision
@onready var crouch_collision: CollisionShape2D = $CrouchCollision
@onready var ceiling_raycast: RayCast2D = $CeilingRayCast
@onready var plunge_raycast: RayCast2D = $PlungeRayCast
@onready var stealth_raycast: RayCast2D = $StealthRayCast
@onready var melee_hitbox: HitboxComponent = $MeleeHitbox
@onready var hurtbox_component: HurtboxComponent = $HurtboxComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var invulnerability_component: InvulnerabilityComponent = $InvulnerabilityComponent
@onready var parry_component: ParryComponent = $ParryComponent
@onready var stealth_component: StealthComponent = $StealthComponent
@onready var target_lock_system: TargetLockSystem = $TargetLockSystem
@onready var grappling_hook: GrapplingHook = $GrapplingHook
@onready var camera: PlayerCamera = $Camera2D

# Subsystems
@onready var stamina_component: StaminaComponent = $StaminaComponent
@onready var inventory: PlayerInventory = $PlayerInventory
@export var player_stats: PlayerStats = null
@onready var inventory_ui: CanvasLayer = $InventoryUI

var projectile_scene: PackedScene = preload("res://Game/Combat/player_projectile.tscn")

func _ready() -> void:
	add_to_group("player")
	
	if player_stats == null:
		player_stats = PlayerStats.new()
	
	# Load default weapons & inventory
	_load_initial_inventory()
	
	# Initialize stats and derive component maximums
	if player_stats:
		if health_component:
			health_component.max_health = player_stats.get_max_health()
			health_component.current_health = health_component.max_health
		if stamina_component:
			stamina_component.set_max_stamina(player_stats.get_max_stamina())
			stamina_component.reset()
	
	# Setup components
	if hurtbox_component:
		hurtbox_component.health_component = health_component
		hurtbox_component.invulnerability_component = invulnerability_component
		hurtbox_component.parry_component = parry_component
		hurtbox_component.is_blocking_callback = Callable(self, "_is_blocking")
		hurtbox_component.get_defense_callback = Callable(self, "get_defense")
		hurtbox_component.get_block_reduction_callback = Callable(self, "_get_block_reduction")
		hurtbox_component.get_resistance_callback = Callable(self, "get_effective_resistance_multiplier")
		hurtbox_component.attack_parried.connect(_on_attack_parried)
		
	if grappling_hook == null and has_node("GrapplingHook"):
		grappling_hook = $GrapplingHook
	if grappling_hook:
		grappling_hook.setup(self)
		
	if target_lock_system:
		target_lock_system.target_acquired.connect(_on_target_changed)
		target_lock_system.target_lost.connect(_on_target_changed)
		target_lock_system.target_switched.connect(_on_target_changed)
		
	if stealth_component:
		stealth_component.stealth_state_changed.connect(func(stealthed): stealth_changed.emit(stealthed))
		
	if health_component:
		health_component.died.connect(_on_died)
		
	# Setup state machine
	if state_machine:
		state_machine.initialize(self)
		
	set_crouch_collision(false)
	_update_weapon_visual()
	update_facing()

func _load_initial_inventory() -> void:
	var sword_res: WeaponData = load("res://Data/Weapons/sword.tres")
	var halberd_res: WeaponData = load("res://Data/Weapons/halberd.tres")
	var whip_res: WeaponData = load("res://Data/Weapons/whip.tres")
	var bow_res: WeaponData = load("res://Data/Weapons/bow.tres")
	var sniper_res: WeaponData = load("res://Data/Weapons/sniper.tres")
	var arthurs_res: WeaponData = load("res://Data/Weapons/arthurs_guns.tres")
	var basic_armor_res: ArmorData = load("res://Data/Equipment/basic_armor.tres")
	var flask_res: ConsumableData = load("res://Data/Items/healing_flask.tres")
	
	available_weapons = [sword_res, halberd_res, whip_res, bow_res, sniper_res, arthurs_res]
	
	if equipped_melee_weapon == null:
		equipped_melee_weapon = sword_res
	if equipped_ranged_weapon == null:
		equipped_ranged_weapon = bow_res
	if equipped_armor == null:
		equipped_armor = basic_armor_res
		current_armor = equipped_armor
		
	if current_weapon == null:
		current_weapon = equipped_melee_weapon
		
	# Populate inventory if empty
	if inventory and inventory.items.is_empty():
		inventory.add_item(sword_res, 1)
		inventory.add_item(halberd_res, 1)
		inventory.add_item(whip_res, 1)
		inventory.add_item(bow_res, 1)
		inventory.add_item(sniper_res, 1)
		inventory.add_item(arthurs_res, 1)
		inventory.add_item(basic_armor_res, 1)
		if flask_res:
			inventory.add_item(flask_res, 3)

func _physics_process(delta: float) -> void:
	if state_machine:
		state_machine.physics_update(delta)
		
	if target_lock_system:
		target_lock_system.update_targeting(self, delta)

func _unhandled_input(event: InputEvent) -> void:
	# Inventory toggle
	if event.is_action_pressed("inventory"):
		if inventory_ui:
			inventory_ui.toggle_inventory(self)
			get_viewport().set_input_as_handled()
			return
			
	# Weapon switch between equipped melee & ranged (or cycle)
	if event.is_action_pressed("switch_weapon"):
		switch_weapon()
		get_viewport().set_input_as_handled()
		return
		
	# Shield toggle
	if event.is_action_pressed("switch_shield"):
		toggle_shield()
		get_viewport().set_input_as_handled()
		return
		
	# Target lock toggle
	if event.is_action_pressed("lock_on"):
		if target_lock_system:
			target_lock_system.toggle_lock(self, facing_direction)
		get_viewport().set_input_as_handled()
		return
		
	# Target switching
	if event.is_action_pressed("target_left"):
		if target_lock_system:
			target_lock_system.switch_target(-1, self)
		get_viewport().set_input_as_handled()
		return
	elif event.is_action_pressed("target_right"):
		if target_lock_system:
			target_lock_system.switch_target(1, self)
		get_viewport().set_input_as_handled()
		return
		
	if state_machine:
		state_machine.handle_input(event)

func update_facing() -> void:
	if animated_sprite:
		animated_sprite.flip_h = (facing_direction < 0)
		# Align sprite visual center offset
		if facing_direction < 0:
			animated_sprite.position.x = 12.0
		else:
			animated_sprite.position.x = -12.0
			
	if melee_hitbox:
		var reach := current_weapon.range_reach if current_weapon else 36.0
		melee_hitbox.position.x = facing_direction * reach
		
	if plunge_raycast:
		plunge_raycast.target_position = Vector2(0, 160)
		
	if stealth_raycast:
		stealth_raycast.target_position = Vector2(facing_direction * 38.0, 0)
		
	if weapon_visual:
		weapon_visual.flip_h = (facing_direction < 0)
		weapon_visual.position.x = facing_direction * 6.0

func set_crouch_collision(is_crouching: bool) -> void:
	if stand_collision:
		stand_collision.set_deferred("disabled", is_crouching)
	if crouch_collision:
		crouch_collision.set_deferred("disabled", not is_crouching)

func can_stand_up() -> bool:
	if ceiling_raycast:
		ceiling_raycast.force_raycast_update()
		return not ceiling_raycast.is_colliding()
	return true

func can_plunging_attack() -> bool:
	if is_on_floor():
		return false
	if plunge_raycast:
		plunge_raycast.force_raycast_update()
		if plunge_raycast.is_colliding():
			var collider = plunge_raycast.get_collider()
			if collider and collider.is_in_group("enemies"):
				return true
	return false

func can_stealth_attack() -> bool:
	if stealth_raycast:
		stealth_raycast.force_raycast_update()
		if stealth_raycast.is_colliding():
			var collider = stealth_raycast.get_collider()
			if collider and collider.is_in_group("enemies"):
				if "is_unaware" in collider and collider.is_unaware():
					return true
	return false

func get_stealth_target() -> Node2D:
	if stealth_raycast and stealth_raycast.is_colliding():
		var col = stealth_raycast.get_collider()
		if col is Node2D:
			return col
	return null

func spawn_ranged_projectile(pos: Vector2, dir: Vector2, speed: float, dmg: float, type: WeaponData.WeaponType) -> void:
	if projectile_scene:
		var proj := projectile_scene.instantiate() as PlayerProjectile
		proj.setup(pos, dir, speed, dmg, type)
		get_parent().add_child(proj)

func switch_weapon() -> void:
	if current_weapon == equipped_melee_weapon and equipped_ranged_weapon != null:
		equip_weapon(equipped_ranged_weapon)
	elif current_weapon == equipped_ranged_weapon and equipped_melee_weapon != null:
		equip_weapon(equipped_melee_weapon)
	elif equipped_melee_weapon != null:
		equip_weapon(equipped_melee_weapon)
	elif equipped_ranged_weapon != null:
		equip_weapon(equipped_ranged_weapon)
	else:
		cycle_weapon()

func cycle_weapon() -> void:
	if available_weapons.size() <= 1:
		return
	_weapon_index = (_weapon_index + 1) % available_weapons.size()
	equip_weapon(available_weapons[_weapon_index])

func equip_weapon(weapon: WeaponData) -> void:
	if weapon == null:
		return
	if weapon.category == WeaponData.Category.MELEE:
		equipped_melee_weapon = weapon
	elif weapon.category == WeaponData.Category.RANGED:
		equipped_ranged_weapon = weapon
		
	current_weapon = weapon
	_update_weapon_visual()
	update_facing()
	weapon_changed.emit(current_weapon)

func unequip_weapon(weapon: WeaponData) -> void:
	if current_weapon == weapon:
		if weapon == equipped_melee_weapon and equipped_ranged_weapon:
			current_weapon = equipped_ranged_weapon
		elif weapon == equipped_ranged_weapon and equipped_melee_weapon:
			current_weapon = equipped_melee_weapon
		else:
			current_weapon = null
	if equipped_melee_weapon == weapon:
		equipped_melee_weapon = null
	if equipped_ranged_weapon == weapon:
		equipped_ranged_weapon = null
	_update_weapon_visual()
	update_facing()
	weapon_changed.emit(current_weapon)

func _update_weapon_visual() -> void:
	if weapon_visual == null:
		return
	if current_weapon and current_weapon.has_method("get_visual_texture"):
		var tex: Texture2D = current_weapon.get_visual_texture()
		if current_weapon.category == WeaponData.Category.RANGED and tex != null:
			weapon_visual.texture = tex
			weapon_visual.visible = true
			weapon_visual.position = Vector2(facing_direction * 6.0, -2.0)
		else:
			weapon_visual.visible = false
	else:
		weapon_visual.visible = false

func equip_armor(armor: ArmorData) -> void:
	equipped_armor = armor
	current_armor = armor
	if stealth_component and current_armor:
		stealth_component.armor_modifier = current_armor.stealth_modifier
	armor_changed.emit(current_armor)

func unequip_armor() -> void:
	equipped_armor = null
	current_armor = null
	if stealth_component:
		stealth_component.armor_modifier = 1.0
	armor_changed.emit(null)

func toggle_shield() -> void:
	if current_weapon and current_weapon.two_handed:
		# Two-handed weapons cannot wield shield
		has_shield_equipped = false
	else:
		has_shield_equipped = not has_shield_equipped
	shield_toggled.emit(has_shield_equipped)

func has_shield() -> bool:
	return has_shield_equipped and (current_weapon == null or not current_weapon.two_handed)

func get_defense() -> float:
	return current_armor.get_effective_defense() if current_armor else 0.0

func _is_blocking() -> bool:
	return is_blocking and has_shield()

func _get_block_reduction() -> float:
	return 0.75 # 75% block mitigation

func add_xp(amount: int) -> void:
	xp += amount
	xp_changed.emit(xp)

func spend_xp(amount: int) -> bool:
	if xp >= amount:
		xp -= amount
		xp_changed.emit(xp)
		return true
	return false

func set_active_checkpoint(id: String, pos: Vector2) -> void:
	active_checkpoint_id = id
	active_checkpoint_position = pos
	checkpoint_reached.emit(id)

func _on_attack_parried(attack: AttackData) -> void:
	# Check if parried attack was a magic projectile
	if attack.reflect_projectile and attack.attacker:
		var attacker_node = attack.attacker
		if attacker_node.has_method("reflect"):
			attacker_node.reflect(self)

func _on_target_changed(target: Node2D) -> void:
	if camera:
		camera.set_lock_on_target(target)
	target_changed.emit(target)

func _on_died() -> void:
	if state_machine:
		state_machine.change_state("Dead")

func get_save_data() -> Dictionary:
	return {
		"position": {"x": global_position.x, "y": global_position.y},
		"xp": xp,
		"active_checkpoint_id": active_checkpoint_id,
		"active_checkpoint_position": {"x": active_checkpoint_position.x, "y": active_checkpoint_position.y},
		"has_shield": has_shield_equipped,
		"stats": player_stats.to_dict() if player_stats else {},
		"equipped_melee": equipped_melee_weapon.id if equipped_melee_weapon else "",
		"equipped_ranged": equipped_ranged_weapon.id if equipped_ranged_weapon else "",
		"equipped_armor": equipped_armor.id if equipped_armor else "",
		"inventory": inventory.get_save_data() if inventory else []
	}

func load_save_data(data: Dictionary) -> void:
	if data.has("position") and data["position"] is Dictionary:
		global_position = Vector2(data["position"].get("x", 0.0), data["position"].get("y", 0.0))
	if data.has("xp"):
		xp = int(data["xp"])
		xp_changed.emit(xp)
	if data.has("active_checkpoint_id"):
		active_checkpoint_id = str(data["active_checkpoint_id"])
	if data.has("active_checkpoint_position") and data["active_checkpoint_position"] is Dictionary:
		active_checkpoint_position = Vector2(data["active_checkpoint_position"].get("x", 0.0), data["active_checkpoint_position"].get("y", 0.0))
	if data.has("has_shield"):
		has_shield_equipped = bool(data["has_shield"])
		shield_toggled.emit(has_shield_equipped)
	if data.has("stats") and player_stats and data["stats"] is Dictionary:
		player_stats.from_dict(data["stats"])
		if health_component:
			health_component.max_health = player_stats.get_max_health()
		if stamina_component:
			stamina_component.set_max_stamina(player_stats.get_max_stamina())

func set_boss_modifier(mod: BossModifier) -> void:
	active_boss_modifier = mod
	if health_component:
		if mod and mod.type == BossModifier.ModifierType.HEALTH:
			health_component.set_temporary_boss_health_multiplier(1.0 + mod.magnitude)
		else:
			health_component.set_temporary_boss_health_multiplier(1.0)
	boss_modifier_changed.emit(active_boss_modifier)

func clear_boss_modifier() -> void:
	active_boss_modifier = null
	if health_component:
		health_component.set_temporary_boss_health_multiplier(1.0)
	boss_modifier_changed.emit(null)

func has_boss_modifier() -> bool:
	return active_boss_modifier != null

func get_boss_modifier() -> BossModifier:
	return active_boss_modifier

func get_effective_move_speed() -> float:
	var mult: float = 1.0
	if active_boss_modifier and active_boss_modifier.type == BossModifier.ModifierType.MOVEMENT_SPEED:
		mult = 1.0 + active_boss_modifier.magnitude
	return move_speed * mult

func get_effective_attack_multiplier() -> float:
	if active_boss_modifier and active_boss_modifier.type == BossModifier.ModifierType.ATTACK:
		return 1.0 + active_boss_modifier.magnitude
	return 1.0

func get_effective_range_multiplier() -> float:
	if active_boss_modifier and active_boss_modifier.type == BossModifier.ModifierType.RANGE:
		return 1.0 + active_boss_modifier.magnitude
	return 1.0

func get_effective_resistance_multiplier() -> float:
	if active_boss_modifier and active_boss_modifier.type == BossModifier.ModifierType.RESISTANCE:
		return 1.0 + active_boss_modifier.magnitude
	return 1.0

