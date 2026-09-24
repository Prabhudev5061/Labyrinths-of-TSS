class_name BuffQuestionData
extends Resource

@export var id: String = ""
@export_multiline var question_text: String = ""
@export var answers: Array[String] = []
@export var correct_answer_index: int = 0
@export_multiline var explanation: String = ""
@export var enabled: bool = true

func is_correct(index: int) -> bool:
	return index == correct_answer_index

func get_correct_answer_text() -> String:
	if correct_answer_index >= 0 and correct_answer_index < answers.size():
		return answers[correct_answer_index]
	return ""
