class_name BuffProviderUI
extends CanvasLayer

signal closed

@onready var panel: PanelContainer = $CenterContainer/PanelContainer
@onready var title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var question_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/QuestionContainer
@onready var question_text_label: Label = $CenterContainer/PanelContainer/VBoxContainer/QuestionContainer/QuestionTextLabel
@onready var answers_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/QuestionContainer/AnswersContainer

@onready var result_container: VBoxContainer = $CenterContainer/PanelContainer/VBoxContainer/ResultContainer
@onready var result_title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ResultContainer/ResultTitleLabel
@onready var effect_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ResultContainer/EffectLabel
@onready var scope_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ResultContainer/ScopeLabel
@onready var explanation_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ResultContainer/ExplanationLabel

@onready var close_button: Button = $CenterContainer/PanelContainer/VBoxContainer/CloseButton

var seer_ref: BuffProviderNPC = null
var player_ref: Player = null
var current_question: BuffQuestionData = null

func _ready() -> void:
	visible = false
	if close_button:
		close_button.pressed.connect(close_dialogue)

func open_question(seer: BuffProviderNPC, player: Player, question: BuffQuestionData) -> void:
	seer_ref = seer
	player_ref = player
	current_question = question
	visible = true
	
	result_container.visible = false
	question_container.visible = true
	
	title_label.text = "THE VEILED SEER"
	question_text_label.text = question.question_text if question else "No question available."
	
	# Populate answers
	for child in answers_container.get_children():
		child.queue_free()
		
	if question:
		for i in range(question.answers.size()):
			var btn := Button.new()
			btn.text = "%c) %s" % [65 + i, question.answers[i]]
			btn.custom_minimum_size = Vector2(300, 26)
			btn.add_theme_font_size_override("font_size", 11)
			btn.pressed.connect(_on_answer_selected.bind(i))
			answers_container.add_child(btn)

func _on_answer_selected(index: int) -> void:
	if seer_ref == null or player_ref == null:
		return
		
	var outcome := seer_ref.answer_current_question(player_ref, index)
	show_result(outcome)

func show_result(outcome: Dictionary) -> void:
	question_container.visible = false
	result_container.visible = true
	
	var is_correct: bool = outcome.get("is_correct", false)
	var mod: BossModifier = outcome.get("modifier")
	var expl: String = outcome.get("explanation", "")
	
	if is_correct:
		result_title_label.text = "TRIAL ACCEPTED — BLESSING GRANTED"
		result_title_label.set("theme_override_colors/font_color", Color(0.4, 0.95, 0.4))
	else:
		result_title_label.text = "TRIAL FAILED — CURSE INFLICTED"
		result_title_label.set("theme_override_colors/font_color", Color(0.95, 0.35, 0.35))
		
	if mod:
		effect_label.text = "Modifier: %s" % mod.get_formatted_text()
		effect_label.set("theme_override_colors/font_color", Color(0.4, 0.9, 1.0) if is_correct else Color(1.0, 0.5, 0.4))
		scope_label.text = "Effect Scope: Applies only during this level's boss battle."
	else:
		effect_label.text = "No modifier applied."
		scope_label.text = ""
		
	explanation_label.text = expl

func open_completed_dialogue(seer: BuffProviderNPC, player: Player, mod: BossModifier) -> void:
	seer_ref = seer
	player_ref = player
	visible = true
	
	question_container.visible = false
	result_container.visible = true
	
	result_title_label.text = "THE VEILED SEER"
	result_title_label.set("theme_override_colors/font_color", Color(0.8, 0.7, 0.9))
	
	if mod:
		effect_label.text = "Active Trial Modifier: %s" % mod.get_formatted_text()
		effect_label.set("theme_override_colors/font_color", Color(0.4, 0.9, 1.0) if mod.is_buff else Color(1.0, 0.5, 0.4))
		scope_label.text = "Effect Scope: Applies only during this level's boss battle."
	else:
		effect_label.text = "No trial modifier active."
		scope_label.text = ""
		
	explanation_label.text = "Your trial is concluded. Enter the chamber and face the guardian."

func close_dialogue() -> void:
	visible = false
	closed.emit()
