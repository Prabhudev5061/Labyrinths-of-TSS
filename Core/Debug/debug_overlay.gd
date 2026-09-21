extends CanvasLayer

@onready var fps_label: Label = $MarginContainer/VBoxContainer/FPSLabel
@onready var version_label: Label = $MarginContainer/VBoxContainer/VersionLabel

func _ready() -> void:
	var version_str: String = ProjectSettings.get_setting("application/config/version", "0.1.0")
	version_label.text = "Version: " + version_str

func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
