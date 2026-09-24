class_name TraderStockItem
extends Resource

@export var item: ItemData = null
@export var custom_price: int = -1 # -1 to use item.buy_price
@export var stock: int = -1 # -1 for unlimited, or positive integer
@export var is_available: bool = true

func get_base_price() -> int:
	if custom_price >= 0:
		return custom_price
	if item:
		return item.buy_price
	return 50

func get_final_price(discount_mult: float = 1.0) -> int:
	return max(1, int(round(float(get_base_price()) * discount_mult)))

func has_stock() -> bool:
	return stock < 0 or stock > 0

func reduce_stock(amount: int = 1) -> void:
	if stock > 0:
		stock = max(0, stock - amount)
