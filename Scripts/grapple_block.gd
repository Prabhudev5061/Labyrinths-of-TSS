class_name GrappleBlock
extends Node2D

@onready var animated_sprite: AnimatedSprite2D = $StaticBody2D/AnimatedSprite2D
@onready var static_body: StaticBody2D = $StaticBody2D

func _ready() -> void:
	add_to_group("grapple_block")
	if static_body:
		static_body.add_to_group("grapple_block")
	set_grappled(false)

func set_grappled(active: bool) -> void:
	if not animated_sprite:
		animated_sprite = get_node_or_null("StaticBody2D/AnimatedSprite2D")
	if animated_sprite and animated_sprite.sprite_frames:
		if active:
			if animated_sprite.sprite_frames.has_animation("Grappled"):
				animated_sprite.play("Grappled")
			elif animated_sprite.sprite_frames.has_animation("grappled"):
				animated_sprite.play("grappled")
		else:
			if animated_sprite.sprite_frames.has_animation("Idle"):
				animated_sprite.play("Idle")
			elif animated_sprite.sprite_frames.has_animation("idle"):
				animated_sprite.play("idle")

func get_grapple_position() -> Vector2:
	return global_position
