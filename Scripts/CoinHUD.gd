class_name CoinHUD
extends CanvasLayer

@onready var label: Label = $MarginContainer/Label


func _ready() -> void:
	if label == null:
		label = find_child("Label", true, false)
	
	var gs = get_node_or_null("/root/GameState")
	if gs != null:
		if not gs.coin_collected.is_connected(_on_coin_collected):
			gs.coin_collected.connect(_on_coin_collected)
		_update_display(gs.get_collected(), gs.get_total())


func _on_coin_collected(collected: int, total: int) -> void:
	_update_display(collected, total)


func _update_display(collected: int, total: int) -> void:
	if label != null:
		label.text = "Coins: %d / %d" % [collected, total]
