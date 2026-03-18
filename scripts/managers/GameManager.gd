## GameManager.gd
## Autoload singleton — global state for Smash Bros style 1v1 / 2v2 / 4v4.
extends Node

# ─── Enums ────────────────────────────────────────────────────────────────────
enum GameMode    { STORY_SOLO, STORY_COOP, VS_FFA, VS_TEAMS }
enum MatchType   { ONE_VS_ONE, TWO_VS_TWO, FOUR_FREE_FOR_ALL }
enum TimerSetting{ SIXTY = 60, NINETY = 90, INFINITE = -1 }
enum RoundCount  { ONE = 1, TWO = 2, THREE = 3 }

# ─── Match setup (written by menus, read by VSBattle) ────────────────────────
var current_mode: GameMode     = GameMode.VS_FFA
var match_type:   MatchType    = MatchType.ONE_VS_ONE
var vs_timer:     TimerSetting = TimerSetting.NINETY
var vs_round_count: RoundCount = RoundCount.TWO
var stock_count:  int          = 3     # Lives per player (Smash style)

## fighters[i] = { "scene": path, "team": 0|1, "player_index": 1..4, "name": str }
var fighters: Array[Dictionary] = []

# ─── Scores (updated by VSBattle) ─────────────────────────────────────────────
var vs_scores: Dictionary = {}   # player_index → wins
var vs_current_round: int = 1

# ─── Story state ──────────────────────────────────────────────────────────────
var current_level_index: int = 0
var story_levels: Array[String] = [
	"res://scenes/levels/LevelLapuLapu.tscn",
	"res://scenes/levels/LevelBlackbeard.tscn",
	"res://scenes/levels/LevelMusashi.tscn",
	"res://scenes/levels/LevelCaesar.tscn",
	"res://scenes/levels/LevelThutmose.tscn",
]
var companions: Array[String] = []

# ─── Audio ────────────────────────────────────────────────────────────────────
var master_volume: float = 1.0
var sfx_volume:    float = 1.0
var music_volume:  float = 1.0

# ─── Navigation helpers ───────────────────────────────────────────────────────
func go_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")

func go_to_character_select() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/VSCharacterSelect.tscn")

func go_to_vs_battle() -> void:
	vs_scores.clear()
	vs_current_round = 1
	for f in fighters:
		vs_scores[f["player_index"]] = 0
	get_tree().change_scene_to_file("res://scenes/levels/VSBattle.tscn")

func go_to_next_level() -> void:
	current_level_index += 1
	if current_level_index >= story_levels.size():
		get_tree().change_scene_to_file("res://scenes/ui/EndingScreen.tscn")
	else:
		get_tree().change_scene_to_file(story_levels[current_level_index])

func start_story_mode(players: int = 1) -> void:
	current_mode = GameMode.STORY_SOLO if players == 1 else GameMode.STORY_COOP
	current_level_index = 0
	companions.clear()
	get_tree().change_scene_to_file(story_levels[0])

func add_companion(id: String) -> void:
	if id not in companions:
		companions.append(id)

# ─── Match setup helpers ──────────────────────────────────────────────────────
func setup_1v1(p1_scene: String, p2_scene: String) -> void:
	match_type = MatchType.ONE_VS_ONE
	current_mode = GameMode.VS_FFA
	fighters = [
		{ "scene": p1_scene, "team": 0, "player_index": 1, "name": "P1" },
		{ "scene": p2_scene, "team": 1, "player_index": 2, "name": "P2" },
	]

func setup_2v2(p1: String, p2: String, p3: String, p4: String) -> void:
	match_type = MatchType.TWO_VS_TWO
	current_mode = GameMode.VS_TEAMS
	fighters = [
		{ "scene": p1, "team": 0, "player_index": 1, "name": "P1" },
		{ "scene": p2, "team": 1, "player_index": 2, "name": "P2" },
		{ "scene": p3, "team": 0, "player_index": 3, "name": "P3" },
		{ "scene": p4, "team": 1, "player_index": 4, "name": "P4" },
	]

func setup_4ffa(scenes: Array[String]) -> void:
	match_type = MatchType.FOUR_FREE_FOR_ALL
	current_mode = GameMode.VS_FFA
	fighters = []
	for i in range(min(scenes.size(), 4)):
		fighters.append({ "scene": scenes[i], "team": i, "player_index": i + 1, "name": "P%d" % (i+1) })
