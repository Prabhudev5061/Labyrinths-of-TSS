class_name Interactable
extends Area2D

## Emitted when an interacting player triggers this object.
signal interacted(player: Node2D)

## Prompt text shown to the player when within range (e.g. for future HUD prompt popups).
@export var prompt_text: String = "Interact"

## If false, interaction is temporarily disabled.
@export var is_interactable: bool = true


func _ready() -> void:
	add_to_group("interactable")
	# Collision Layer 4 (bitmask 8) is designated for interactive world objects
	collision_layer = 8
	collision_mask = 0


## Called when the player presses KeyInteract (L) while within interaction range.
## Override this method in derived classes (NPCs, chests, levers, lore shrines, etc.).
##
## Example NPC extension:
##   class_name NPC extends Interactable
##   func interact(player: Node2D) -> void:
##       super.interact(player)
##       DialogueManager.show_dialogue("Hello traveler!", self)
##
## Example Chest extension:
##   class_name TreasureChest extends Interactable
##   func interact(player: Node2D) -> void:
##       super.interact(player)
##       open_chest()
func interact(player: Node2D) -> void:
	if not is_interactable:
		return
	interacted.emit(player)
