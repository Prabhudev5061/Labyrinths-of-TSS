class_name ConsumableData
extends ItemData

@export var heal_amount: float = 40.0
@export var stamina_restore: float = 30.0

func _init() -> void:
	item_category = ItemCategory.CONSUMABLES
	is_usable = true
	is_stackable = true
	is_equippable = false

func use_item(target_player: Node) -> bool:
	if target_player == null:
		return false
		
	var used := false
	
	var hc = target_player.get("health_component")
	if hc == null and target_player.has_node("HealthComponent"):
		hc = target_player.get_node("HealthComponent")
		
	if hc and heal_amount > 0.0:
		if hc.current_health < hc.max_health:
			hc.heal(heal_amount)
			used = true
			
	var sc = target_player.get("stamina_component")
	if sc == null and target_player.has_node("StaminaComponent"):
		sc = target_player.get_node("StaminaComponent")
		
	if sc and stamina_restore > 0.0:
		if sc.current_stamina < sc.max_stamina:
			sc.restore_stamina(stamina_restore)
			used = true
			
	return used
