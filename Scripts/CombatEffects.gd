class_name CombatEffects
extends RefCounted

const BLOOD_SCENE = preload("res://Scenes/Blood.tscn")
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
