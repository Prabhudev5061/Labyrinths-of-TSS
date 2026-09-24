class_name BuffProviderNPC
extends NPCBase

signal question_answered(is_correct: bool, modifier: BossModifier)

@export var wizard_name: String = "The Veiled Seer"
@export var question_pool: Array[BuffQuestionData] = []

var current_question: BuffQuestionData = null
var trial_completed: bool = false
var awarded_modifier: BossModifier = null

var buff_ui_scene: PackedScene = preload("res://UI/HUD/buff_provider_ui.tscn")
var buff_ui: Node = null

# For deterministic test injection
var forced_buff_type: int = -1 # -1 = randomized, 0..4 = forced type

func _setup_npc() -> void:
	npc_name = wizard_name
	prompt_message = "Consult The Veiled Seer"
	_load_default_questions()

func _load_default_questions() -> void:
	if question_pool.is_empty():
		var q_paths: Array[String] = [
			"res://Data/Questions/q1_vdit_origin.tres",
			"res://Data/Questions/q2_forging_cost.tres",
			"res://Data/Questions/q3_stamina_rule.tres",
			"res://Data/Questions/q4_boss_loot.tres",
			"res://Data/Questions/q5_labyrinth_guard.tres",
		]
		for path in q_paths:
			if ResourceLoader.exists(path):
				var q := load(path) as BuffQuestionData
				if q and q.enabled:
					question_pool.append(q)

func _on_interact(player: Player) -> void:
	if buff_ui == null:
		buff_ui = buff_ui_scene.instantiate()
		add_child(buff_ui)
		buff_ui.closed.connect(close_interface)
	
	if not trial_completed:
		if current_question == null:
			pick_random_question()
		buff_ui.open_question(self, player, current_question)
	else:
		buff_ui.open_completed_dialogue(self, player, awarded_modifier)

func pick_random_question() -> BuffQuestionData:
	if question_pool.is_empty():
		_load_default_questions()
	if question_pool.is_empty():
		return null
	var idx := randi() % question_pool.size()
	current_question = question_pool[idx]
	return current_question

func select_question_by_id(q_id: String) -> BuffQuestionData:
	for q in question_pool:
		if q.id == q_id:
			current_question = q
			return q
	return null

func answer_current_question(player: Player, answer_idx: int) -> Dictionary:
	if current_question == null or trial_completed:
		return {"success": false, "is_correct": false, "modifier": null, "explanation": ""}
		
	var is_correct := current_question.is_correct(answer_idx)
	var mod_type: BossModifier.ModifierType
	
	if forced_buff_type >= 0 and forced_buff_type <= 4:
		mod_type = forced_buff_type as BossModifier.ModifierType
	else:
		# Pick one of the 5 types randomly
		mod_type = (randi() % 5) as BossModifier.ModifierType
		
	var mod := BossModifier.create(mod_type, is_correct, wizard_name)
	awarded_modifier = mod
	trial_completed = true
	
	if player:
		player.set_boss_modifier(mod)
		
	question_answered.emit(is_correct, mod)
	return {
		"success": true,
		"is_correct": is_correct,
		"modifier": mod,
		"explanation": current_question.explanation
	}

func reset_trial() -> void:
	trial_completed = false
	awarded_modifier = null
	current_question = null
	forced_buff_type = -1

func _draw() -> void:
	if has_node("Sprite2D") or has_node("AnimatedSprite2D"):
		return
	# Shady Wizard Visual Placeholder
	# Robes
	draw_polygon([Vector2(-12, 14), Vector2(12, 14), Vector2(8, -18), Vector2(-8, -18)], [Color(0.22, 0.16, 0.32)])
	# Hood
	draw_polygon([Vector2(-9, -16), Vector2(9, -16), Vector2(0, -32)], [Color(0.16, 0.12, 0.24)])
	# Glowing Mystic Eyes
	draw_circle(Vector2(-3, -22), 1.5, Color(0.4, 0.95, 0.9))
	draw_circle(Vector2(3, -22), 1.5, Color(0.4, 0.95, 0.9))
	# Staff
	draw_line(Vector2(14, 14), Vector2(14, -28), Color(0.45, 0.3, 0.2), 2.0)
	draw_circle(Vector2(14, -29), 3.5, Color(0.7, 0.3, 0.9))
