class_name CombatEffects
extends RefCounted

const BLOOD_SCENE = preload("res://Scenes/Blood.tscn")
const PICKUP_BURST_SCENE = preload("res://Scenes/PickupBurst.tscn")
const HEAL_ORB_SCENE = preload("res://Scenes/HealOrb.tscn")
const FLASH_SHADER = preload("res://Shaders/hit_flash.gdshader")

## Spawns the enhanced Blood particle effect at the hit position oriented away from the attacker.
static func spawn_blood(tree: SceneTree, hit_position: Vector2, hit_direction: Vector2 = Vector2.ZERO, damage: int = 10) -> void:
	if tree == null:
		return
	var scene_root = tree.current_scene
	if scene_root == null:
		return
	
	var blood = BLOOD_SCENE.instantiate() as CPUParticles2D
	if blood == null:
		return
	
	scene_root.add_child(blood)
	if blood.has_method("setup"):
		blood.setup(hit_position, hit_direction, damage)
	else:
		blood.global_position = hit_position
		if hit_direction != Vector2.ZERO:
			blood.rotation = hit_direction.angle()
		blood.restart()
		blood.emitting = true


## Spawns a reusable confetti / sparkle burst at the given position, parented to the level.
## Example usage for coins or other collectables:
##   CombatEffects.spawn_pickup_burst(self, global_position)
##   CombatEffects.spawn_pickup_burst(self, global_position, Color.CYAN, Color.WHITE)
static func spawn_pickup_burst(caller: Node, spawn_position: Vector2, color_a: Color = Color(1.0, 0.85, 0.2, 1.0), color_b: Color = Color(1.0, 1.0, 0.75, 1.0)) -> CPUParticles2D:
	if caller == null or not is_instance_valid(caller):
		return null
	var tree: SceneTree = null
	if caller.is_inside_tree():
		tree = caller.get_tree()
	else:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var parent: Node = tree.current_scene
	if parent == null:
		parent = caller.get_parent()
	if parent == null:
		parent = tree.root
	if parent == null:
		return null
	
	var burst = PICKUP_BURST_SCENE.instantiate() as CPUParticles2D
	if burst == null:
		return null
	
	parent.add_child(burst)
	if burst.has_method("setup"):
		burst.setup(spawn_position, color_a, color_b)
	else:
		burst.global_position = spawn_position
		burst.restart()
		burst.emitting = true
	return burst


## Spawns a cluster of homing blood heal orbs that fly to the player and restore health on arrival.
## Example usage in an enemy's death handler:
##   CombatEffects.spawn_heal_orbs(self, global_position, player, heal_amount, orb_count)
static func spawn_heal_orbs(caller: Node, from_position: Vector2, target: Node2D = null, total_heal: int = 10, orb_count: int = 5, heal_per_orb_override: int = 0) -> Array[Node]:
	var spawned: Array[Node] = []
	if caller == null or not is_instance_valid(caller):
		return spawned
	
	var tree: SceneTree = null
	if caller.is_inside_tree():
		tree = caller.get_tree()
	else:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return spawned
	
	# Resolve player target if not explicitly passed
	if target == null or not is_instance_valid(target):
		target = tree.get_first_node_in_group("player") as Node2D
	
	# If player is dead or missing, do not spawn heal orbs
	if target == null or not is_instance_valid(target) or target.get("IsDead") == true:
		return spawned
	
	var parent: Node = tree.current_scene
	if parent == null:
		parent = caller.get_parent()
	if parent == null:
		parent = tree.root
	if parent == null:
		return spawned
	
	var count = maxi(1, orb_count)
	var heal_per_orb = heal_per_orb_override if heal_per_orb_override > 0 else maxi(1, int(round(float(total_heal) / float(count))))
	
	for i in range(count):
		var orb = HEAL_ORB_SCENE.instantiate() as Node2D
		if orb == null:
			continue
		parent.add_child(orb)
		if orb.has_method("setup"):
			var spread_angle = (float(i) / float(count)) * TAU
			orb.setup(from_position, target, heal_per_orb, Vector2.from_angle(spread_angle))
		else:
			orb.global_position = from_position
		spawned.append(orb)
	
	return spawned


## Causes the given sprite to blink with a clear white flash (pulsing 3 times over duration).
## Cancels any existing blink on this sprite to prevent conflicts and guarantee a clean reset.
static func blink_sprite(sprite: CanvasItem, duration: float = 0.35, flash_color: Color = Color.WHITE) -> Tween:
	if sprite == null or not is_instance_valid(sprite):
		return null
	
	var mat = ensure_flash_material(sprite)
	if mat == null:
		return null
	
	# Kill existing active blink tween if running and reset state immediately
	if sprite.has_meta("_blink_tween"):
		var old_tween = sprite.get_meta("_blink_tween") as Tween
		if old_tween and is_instance_valid(old_tween) and old_tween.is_valid():
			old_tween.kill()
		sprite.remove_meta("_blink_tween")
	
	mat.set_shader_parameter("flash_color", flash_color)
	mat.set_shader_parameter("flash_modifier", 0.0)
	sprite.self_modulate = Color.WHITE
	
	var tween = sprite.create_tween()
	if tween == null:
		return null
	
	sprite.set_meta("_blink_tween", tween)
	
	# Pulse 3 times over duration for an obvious, punchy hit blink
	var pulse_count = 3
	var pulse_duration = maxf(0.06, duration / float(pulse_count))
	
	for i in range(pulse_count):
		tween.tween_method(func(val: float):
			if is_instance_valid(mat):
				mat.set_shader_parameter("flash_modifier", val)
		, 1.0, 0.0, pulse_duration)
	
	tween.finished.connect(func():
		if is_instance_valid(mat):
			mat.set_shader_parameter("flash_modifier", 0.0)
		if is_instance_valid(sprite):
			sprite.self_modulate = Color.WHITE
			if sprite.has_meta("_blink_tween"):
				sprite.remove_meta("_blink_tween")
	)
	
	return tween


## Ensures a ShaderMaterial with hit_flash.gdshader is present and unique to this instance.
static func ensure_flash_material(sprite: CanvasItem) -> ShaderMaterial:
	if sprite.material is ShaderMaterial:
		var sm = sprite.material as ShaderMaterial
		if sm.shader == FLASH_SHADER:
			return sm
	
	var new_mat = ShaderMaterial.new()
	new_mat.shader = FLASH_SHADER
	new_mat.resource_local_to_scene = true
	sprite.material = new_mat
	return new_mat
