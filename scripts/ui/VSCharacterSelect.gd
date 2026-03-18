## VSCharacterSelect.gd
## Supports 1v1, 2v2, and 4-player FFA character selection.
extends Control

const CHARACTERS: Array[Dictionary] = [
	{ "id": "king_arthur", "name": "King Arthur",      "scene": "res://scenes/characters/FighterKingArthur.tscn"  },
	{ "id": "lapu_lapu",   "name": "Lapu-Lapu",        "scene": "res://scenes/characters/FighterLapuLapu.tscn"    },
	{ "id": "blackbeard",  "name": "Blackbeard",       "scene": "res://scenes/characters/FighterBlackbeard.tscn"  },
	{ "id": "musashi",     "name": "Musashi Miyamoto", "scene": "res://scenes/characters/FighterMusashi.tscn"     },
	{ "id": "caesar",      "name": "Julius Caesar",    "scene": "res://scenes/characters/FighterCaesar.tscn"      },
	{ "id": "thutmose",    "name": "Thutmose III",     "scene": "res://scenes/characters/FighterThutmose.tscn"    },
	{ "id": "mitchell",    "name": "Mitchell Cassidy", "scene": "res://scenes/characters/FighterMitchell.tscn"    },
	{ "id": "victor",      "name": "Victor Mortis",    "scene": "res://scenes/characters/FighterVictor.tscn"      },
]

# Team color names shown in UI
const TEAM_LABELS := ["🔴 Red Team", "🔵 Blue Team", "🟢 Green Team", "🟡 Yellow Team"]
const TEAM_COLORS := [Color(1,0.4,0.4,1), Color(0.4,0.6,1,1), Color(0.4,1,0.5,1), Color(1,0.85,0.3,1)]

@onready var char_grid:       GridContainer   = $CharGrid
@onready var player_slots:    VBoxContainer   = $PlayerSlots
@onready var start_button:    Button          = $BottomRow/StartButton
@onready var back_button:     Button          = $BottomRow/BackButton
@onready var mode_label:      Label           = $ModeLabel

# How many players need to pick (set from GameManager)
var num_players: int = 2
var picks: Array[String] = []        # scene paths, one per player
var pick_labels: Array[Label] = []   # UI labels showing each player's pick

func _ready() -> void:
	# Determine player count from match type
	match GameManager.match_type:
		GameManager.MatchType.ONE_VS_ONE:           num_players = 2
		GameManager.MatchType.TWO_VS_TWO:           num_players = 4
		GameManager.MatchType.FOUR_FREE_FOR_ALL:    num_players = 4

	picks.resize(num_players)
	picks.fill("")

	_setup_mode_label()
	_build_player_slots()
	_build_char_grid()
	start_button.disabled = true
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _setup_mode_label() -> void:
	match GameManager.match_type:
		GameManager.MatchType.ONE_VS_ONE:        mode_label.text = "1 v 1"
		GameManager.MatchType.TWO_VS_TWO:        mode_label.text = "2 v 2  —  Team Battle"
		GameManager.MatchType.FOUR_FREE_FOR_ALL: mode_label.text = "4-Player  Free For All"

func _build_player_slots() -> void:
	# Clear old children
	for c in player_slots.get_children():
		c.queue_free()
	pick_labels.clear()

	for i in range(num_players):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		player_slots.add_child(row)

		# Team badge (2v2 only)
		if GameManager.match_type == GameManager.MatchType.TWO_VS_TWO:
			var team_id := i % 2
			var badge := Label.new()
			badge.text = TEAM_LABELS[team_id]
			badge.add_theme_color_override("font_color", TEAM_COLORS[team_id])
			badge.add_theme_font_size_override("font_size", 13)
			badge.custom_minimum_size = Vector2(130, 0)
			row.add_child(badge)

		var p_lbl := Label.new()
		p_lbl.text = "P%d:  — pick a fighter —" % (i + 1)
		p_lbl.add_theme_color_override("font_color", TEAM_COLORS[i % TEAM_COLORS.size()])
		p_lbl.add_theme_font_size_override("font_size", 15)
		p_lbl.custom_minimum_size = Vector2(320, 0)
		row.add_child(p_lbl)
		pick_labels.append(p_lbl)

func _build_char_grid() -> void:
	for c in char_grid.get_children():
		c.queue_free()
	for i in range(CHARACTERS.size()):
		var btn := Button.new()
		btn.text = CHARACTERS[i]["name"]
		btn.custom_minimum_size = Vector2(148, 58)
		btn.add_theme_font_size_override("font_size", 14)
		var ci := i
		btn.pressed.connect(func(): _on_char_pressed(ci))
		char_grid.add_child(btn)

func _on_char_pressed(char_index: int) -> void:
	# Find next player who hasn't picked yet
	var next_player := -1
	for i in range(num_players):
		if picks[i] == "":
			next_player = i
			break
	if next_player == -1:
		return  # All picked

	picks[next_player] = CHARACTERS[char_index]["scene"]
	pick_labels[next_player].text = "P%d:  %s  ✓" % [next_player + 1, CHARACTERS[char_index]["name"]]

	# Mark button used
	char_grid.get_child(char_index).modulate = TEAM_COLORS[next_player % TEAM_COLORS.size()]
	char_grid.get_child(char_index).disabled = true

	# Check if all picked
	if picks.all(func(p): return p != ""):
		start_button.disabled = false

func _on_start_pressed() -> void:
	match GameManager.match_type:
		GameManager.MatchType.ONE_VS_ONE:
			GameManager.setup_1v1(picks[0], picks[1])
		GameManager.MatchType.TWO_VS_TWO:
			GameManager.setup_2v2(picks[0], picks[1], picks[2], picks[3])
		GameManager.MatchType.FOUR_FREE_FOR_ALL:
			GameManager.setup_4ffa(picks)
	GameManager.go_to_vs_battle()

func _on_back_pressed() -> void:
	GameManager.go_to_main_menu()
