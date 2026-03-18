## PauseMenu.gd
## Pause overlay — works in both Story and VS Mode.
## Add as a CanvasLayer child to any level scene, or as an autoload.
extends CanvasLayer

@onready var panel: Control = $Panel
@onready var resume_button: Button = $Panel/VBox/ResumeButton
@onready var restart_button: Button = $Panel/VBox/RestartButton
@onready var options_button: Button = $Panel/VBox/OptionsButton
@onready var main_menu_button: Button = $Panel/VBox/MainMenuButton
@onready var options_sub: Control = $Panel/OptionsPanel

var is_paused: bool = false

func _ready() -> void:
	panel.visible = false
	resume_button.pressed.connect(_resume)
	restart_button.pressed.connect(_restart)
	main_menu_button.pressed.connect(_main_menu)
	options_button.pressed.connect(func(): options_sub.visible = true)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_just_pressed("ui_cancel"):
		if is_paused:
			_resume()
		else:
			_pause()

func _pause() -> void:
	is_paused = true
	panel.visible = true
	get_tree().paused = true

func _resume() -> void:
	is_paused = false
	panel.visible = false
	options_sub.visible = false
	get_tree().paused = false

func _restart() -> void:
	get_tree().paused = false
	is_paused = false
	get_tree().reload_current_scene()

func _main_menu() -> void:
	get_tree().paused = false
	is_paused = false
	GameManager.go_to_main_menu()
