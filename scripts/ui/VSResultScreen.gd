## VSResultScreen.gd
## Shown at the end of a VS Mode match — winner announcement, rematch/menu buttons.
extends Control

@onready var winner_label: Label = $WinnerLabel
@onready var p1_score_label: Label = $ScorePanel/P1Score
@onready var p2_score_label: Label = $ScorePanel/P2Score
@onready var rematch_button: Button = $ButtonRow/RematchButton
@onready var char_select_button: Button = $ButtonRow/CharSelectButton
@onready var main_menu_button: Button = $ButtonRow/MainMenuButton

func _ready() -> void:
	_display_results()
	rematch_button.pressed.connect(_on_rematch)
	char_select_button.pressed.connect(_on_char_select)
	main_menu_button.pressed.connect(_on_main_menu)

func _display_results() -> void:
	var p1w: int = GameManager.vs_scores.get("p1", 0)
	var p2w: int = GameManager.vs_scores.get("p2", 0)
	p1_score_label.text = "P1 Wins: %d" % p1w
	p2_score_label.text = "P2 Wins: %d" % p2w

	if p1w > p2w:
		winner_label.text = "🏆 PLAYER 1 WINS THE MATCH!"
	elif p2w > p1w:
		winner_label.text = "🏆 PLAYER 2 WINS THE MATCH!"
	else:
		winner_label.text = "⚔ IT'S A DRAW!"

func _on_rematch() -> void:
	GameManager.vs_scores = { "p1": 0, "p2": 0 }
	# Keep same characters — go directly back to VS Battle
	get_tree().change_scene_to_file("res://scenes/levels/VSBattle.tscn")

func _on_char_select() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/VSCharacterSelect.tscn")

func _on_main_menu() -> void:
	GameManager.go_to_main_menu()
