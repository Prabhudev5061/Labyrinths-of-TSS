class_name AttackPicker
extends RefCounted

## Picks an AttackOption from options based on weights, range, and max_repeats.
static func pick(options: Array, last_name: String = "", repeat_count: int = 0, distance: float = 0.0, max_repeats: int = 2) -> AttackOption:
	if options.is_empty():
		return null
	
	# 1. Filter candidates by weight > 0 and range constraints
	var valid_candidates: Array[AttackOption] = []
	for item in options:
		if not item is AttackOption:
			continue
		var opt = item as AttackOption
		if opt.weight <= 0.0:
			continue
		if distance > 0.0:
			if opt.min_range > 0.0 and distance < opt.min_range:
				continue
			if opt.max_range > 0.0 and distance > opt.max_range:
				continue
		valid_candidates.append(opt)
	
	# Fallback if range filter removed everything: ignore range filter
	if valid_candidates.is_empty():
		for item in options:
			if item is AttackOption and (item as AttackOption).weight > 0.0:
				valid_candidates.append(item as AttackOption)
	
	if valid_candidates.is_empty():
		return options[0] as AttackOption if options[0] is AttackOption else null
	
	# 2. Check max_repeats
	var available: Array[AttackOption] = []
	if repeat_count >= max_repeats and last_name != "":
		for opt in valid_candidates:
			if opt.animation_name != last_name:
				available.append(opt)
		# If the repeating attack was the only valid option, keep it
		if available.is_empty():
			available = valid_candidates
	else:
		available = valid_candidates
	
	# 3. Weighted random selection
	var total_weight: float = 0.0
	for opt in available:
		total_weight += opt.weight
	
	if total_weight <= 0.0:
		return available[0]
	
	var roll: float = randf() * total_weight
	var cumulative: float = 0.0
	for opt in available:
		cumulative += opt.weight
		if roll <= cumulative:
			return opt
	
	return available[-1]
