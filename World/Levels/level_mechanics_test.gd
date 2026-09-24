class_name LevelMechanicsTest
extends LevelBase

@onready var platforms_node: Node2D = $Platforms if has_node("Platforms") else null
@onready var grapple_anchors_node: Node2D = $GrappleAnchors if has_node("GrappleAnchors") else null
@onready var interactables_node: Node2D = $Interactables if has_node("Interactables") else null
@onready var enemies_node: Node2D = $Enemies if has_node("Enemies") else null
@onready var weapons_node: Node2D = $Weapons if has_node("Weapons") else null
@onready var portal_gate: PortalGate = $PortalGate if has_node("PortalGate") else null

func get_grapple_anchors() -> Array[Node]:
	if grapple_anchors_node:
		return grapple_anchors_node.get_children()
	return []

func get_enemies() -> Array[Node]:
	if enemies_node:
		return enemies_node.get_children()
	return []

func get_interactables() -> Array[Node]:
	if interactables_node:
		return interactables_node.get_children()
	return []
