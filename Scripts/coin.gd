class_name Coin
extends Area2D

@export_group("Coin Configuration")
## Point or currency value awarded when this coin is collected.
@export var value: int = 1

## Duration of the pickup scale-up and fade-out animation.
@export var pickup_fade_time: float = 0.2

## Amplitude in pixels of the idle vertical bobbing motion (0.0 disables bobbing).
@export var bob_amount: float = 0.0

## Speed multiplier of the idle bobbing motion.
@export var bob_speed: float = 4.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var coin_id: String = ""
var _collected: bool = false
var _initial_y: float = 0.0
var _time_elapsed: float = 0.0


func _ready() -> void:
	add_to_group("coin")
	
	# Layer 0 (intangible), Mask 1 (detects player body on Layer 1)
	collision_layer = 0
	collision_mask = 1
	
	_initial_y = position.y
	coin_id = String(get_path())
	
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	
	if animated_sprite:
		# "Idle" is the actual 4-frame rotating coin animation in SpriteFrames
		animated_sprite.play("Idle")


func _process(delta: float) -> void:
	if _collected:
		return
	
	# Optional gentle idle bob
	if bob_amount > 0.0:
		_time_elapsed += delta * bob_speed
		position.y = _initial_y + sin(_time_elapsed) * bob_amount


func _on_body_entered(body: Node2D) -> void:
	if _collected:
		return
	
	if body == null or not is_instance_valid(body):
		return
	
	# Only the player can pick up coins (enemies, grapples, and other objects are ignored)
	if not body.is_in_group("player"):
		return
	
	collect()


## Triggers the collection sequence, notifying GameState and playing pickup feedback.
func collect() -> void:
	if _collected:
		return
	_collected = true
	
	# Disable further detection immediately
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	
	# Confetti sparkle particle burst parented to the level
	CombatEffects.spawn_pickup_burst(self, global_position)
	
	# Notify GameState autoload
	var gs = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("collect_coin"):
		gs.collect_coin(self, value)
	
	# SOUND HOOK:
	# Add your audio SFX call here when sound is ready, e.g.:
	# AudioManager.play_sfx("coin_pickup")
	
	# Pickup feedback: scale up slightly and fade out, then free
	var tween = create_tween()
	if tween != null:
		tween.set_parallel(true)
		tween.tween_property(self, "scale", scale * 1.35, pickup_fade_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "modulate:a", 0.0, pickup_fade_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(queue_free)
	else:
		queue_free()
