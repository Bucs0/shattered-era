## VSBattle.gd
## Smash Bros style match — 1v1, 2v2, or 4-player FFA.
## Stocks system, damage %, blast zones, team win detection.
extends Node2D

signal match_over(winning_team: int)

# ─── Spawn positions per player count ────────────────────────────────────────
const SPAWNS := {
	1: Vector2(250, 500),
	2: Vector2(1030, 500),
	3: Vector2(400, 500),
	4: Vector2(880, 500),
}

# ─── Live fighter tracking ────────────────────────────────────────────────────
var fighters: Array = []          # Array of CharacterBody2D
var hud_cards: Array = []         # Array of Control (one per fighter)
var match_running: bool = false
var time_remaining: float = 0.0
var winner_announced: bool = false

# ─── HUD refs ────────────────────────────────────────────────────────────────
@onready var hud:           CanvasLayer = $HUD
@onready var announce_label: Label      = $HUD/AnnounceLabel
@onready var timer_label:    Label      = $HUD/TimerLabel
@onready var cards_container: HBoxContainer = $HUD/CardsContainer
@onready var fighter_p1_slot: Node2D    = $FighterP1
@onready var fighter_p2_slot: Node2D    = $FighterP2
@onready var fighter_p3_slot: Node2D    = $FighterP3
@onready var fighter_p4_slot: Node2D    = $FighterP4

var fighter_slots: Array  # filled in _ready

# ─── Ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	fighter_slots = [fighter_p1_slot, fighter_p2_slot, fighter_p3_slot, fighter_p4_slot]
	_spawn_fighters()
	_build_hud_cards()
	await _show_announce("Ready?", 1.0)
	await _show_announce("FIGHT!", 0.5)
	match_running = true
	var cfg := GameManager.vs_timer
	time_remaining = float(cfg) if cfg > 0 else 0.0

func _spawn_fighters() -> void:
	var fighter_configs: Array = GameManager.fighters
	for i in range(fighter_configs.size()):
		var cfg = fighter_configs[i]
		var scene: PackedScene = load(cfg["scene"])
		if scene == null:
			continue
		var f: CharacterBody2D = scene.instantiate()
		f.player_index = cfg["player_index"]
		f.team = cfg.get("team", i)
		var spawn := SPAWNS.get(i + 1, Vector2(640, 500))
		f.spawn_position = spawn
		f.global_position = spawn
		f.add_to_group("fighter")
		fighter_slots[i].add_child(f)
		fighters.append(f)
		f.fighter_eliminated.connect(func(): _on_fighter_eliminated())
		f.damage_changed.connect(func(pct): _update_hud_card(i, pct))
		f.stock_lost.connect(func(s): _update_stock_card(i, s))

# ─── HUD cards (one per fighter) ─────────────────────────────────────────────
func _build_hud_cards() -> void:
	var team_colors := [Color(1,0.4,0.4), Color(0.4,0.6,1), Color(0.4,1,0.5), Color(1,0.85,0.3)]
	for i in range(fighters.size()):
		var f = fighters[i]
		var card := _make_hud_card(f, i, team_colors[f.team % team_colors.size()])
		cards_container.add_child(card)
		hud_cards.append(card)

func _make_hud_card(fighter, index: int, color: Color) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(200, 90)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	# Name label
	var name_lbl := Label.new()
	name_lbl.text = "P%d  %s" % [fighter.player_index, fighter.character_name]
	name_lbl.add_theme_color_override("font_color", color)
	name_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(name_lbl)

	# Damage %
	var dmg_lbl := Label.new()
	dmg_lbl.text = "0%"
	dmg_lbl.name = "DmgLabel"
	dmg_lbl.add_theme_color_override("font_color", Color.WHITE)
	dmg_lbl.add_theme_font_size_override("font_size", 28)
	vbox.add_child(dmg_lbl)

	# Stocks row
	var stocks_row := HBoxContainer.new()
	stocks_row.name = "StocksRow"
	stocks_row.add_theme_constant_override("separation", 4)
	for _s in range(fighter.max_stocks):
		var dot := Label.new()
		dot.text = "♥"
		dot.add_theme_color_override("font_color", color)
		dot.add_theme_font_size_override("font_size", 16)
		stocks_row.add_child(dot)
	vbox.add_child(stocks_row)

	return panel

func _update_hud_card(index: int, pct: float) -> void:
	if index >= hud_cards.size(): return
	var lbl: Label = hud_cards[index].get_node_or_null("VBoxContainer/DmgLabel")
	if lbl:
		lbl.text = "%d%%" % int(pct)
		# Color shifts red as damage climbs
		var t := clamp(pct / 150.0, 0.0, 1.0)
		lbl.add_theme_color_override("font_color", Color(1.0, 1.0 - t * 0.8, 1.0 - t))

func _update_stock_card(index: int, stocks_remaining: int) -> void:
	if index >= hud_cards.size(): return
	var row: HBoxContainer = hud_cards[index].get_node_or_null("VBoxContainer/StocksRow")
	if row == null: return
	var children := row.get_children()
	for i in range(children.size()):
		children[i].modulate = Color.WHITE if i < stocks_remaining else Color(0.2, 0.2, 0.2, 0.5)

# ─── Process ──────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	if not match_running or winner_announced:
		return

	# Timer
	var cfg := GameManager.vs_timer
	if cfg != GameManager.TimerSetting.INFINITE:
		time_remaining -= delta
		timer_label.text = str(max(0, int(time_remaining)))
		if time_remaining <= 0:
			_handle_time_up()
	else:
		timer_label.text = "∞"

# ─── Win detection ────────────────────────────────────────────────────────────
func _on_fighter_eliminated() -> void:
	if winner_announced: return
	await get_tree().process_frame
	var alive := fighters.filter(func(f): return not f.is_eliminated)

	if GameManager.current_mode == GameManager.GameMode.VS_TEAMS:
		# Check if one whole team is wiped
		var teams_alive := {}
		for f in alive:
			teams_alive[f.team] = true
		if teams_alive.size() <= 1:
			var winning_team: int = teams_alive.keys()[0] if teams_alive.size() == 1 else -1
			_declare_team_winner(winning_team)
	else:
		# FFA — last one standing wins
		if alive.size() == 1:
			_declare_fighter_winner(alive[0])
		elif alive.size() == 0:
			_declare_draw()

func _handle_time_up() -> void:
	if winner_announced: return
	match_running = false
	# Winner = fighter (or team) with most stocks remaining
	if GameManager.current_mode == GameManager.GameMode.VS_TEAMS:
		var team_stocks := {}
		for f in fighters:
			var t: int = f.team
			team_stocks[t] = team_stocks.get(t, 0) + f.stocks
		var best_team := 0
		var best_count := -1
		for t in team_stocks:
			if team_stocks[t] > best_count:
				best_count = team_stocks[t]
				best_team = t
		_declare_team_winner(best_team)
	else:
		var best: CharacterBody2D = null
		var best_stocks := -1
		var best_dmg := 999.0
		for f in fighters:
			if f.stocks > best_stocks or (f.stocks == best_stocks and f.damage_pct < best_dmg):
				best = f
				best_stocks = f.stocks
				best_dmg = f.damage_pct
		if best:
			_declare_fighter_winner(best)
		else:
			_declare_draw()

func _declare_fighter_winner(f: CharacterBody2D) -> void:
	winner_announced = true
	match_running = false
	GameManager.vs_scores[f.player_index] = GameManager.vs_scores.get(f.player_index, 0) + 1
	await _show_announce("P%d  %s  Wins!" % [f.player_index, f.character_name], 2.5)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/VSResultScreen.tscn")

func _declare_team_winner(team_id: int) -> void:
	winner_announced = true
	match_running = false
	var color_names := ["Red Team", "Blue Team", "Green Team", "Yellow Team"]
	var name_str := color_names[team_id % color_names.size()]
	await _show_announce(name_str + " Wins!", 2.5)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/VSResultScreen.tscn")

func _declare_draw() -> void:
	winner_announced = true
	match_running = false
	await _show_announce("Draw!", 2.0)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/VSResultScreen.tscn")

func _show_announce(text: String, duration: float) -> void:
	announce_label.text = text
	announce_label.visible = true
	await get_tree().create_timer(duration).timeout
	announce_label.visible = false
