## GameOver.gd
extends Control

@onready var title_label: Label = $TitleLabel

func _ready() -> void:
	title_label.text = "GAME OVER"

func _on_retry_pressed() -> void:
	# Restart current level
	var level_path: String = GameManager.story_levels[GameManager.current_level_index]
	get_tree().change_scene_to_file(level_path)

func _on_main_menu_pressed() -> void:
	GameManager.go_to_main_menu()
