## VSManager.gd
## Manages a VS Mode fight: round timer, round wins, rematch logic.
## Attach to the VS battle scene root.
extends Node

# ─── Signals ─────────────────────────────────────────────────────────────────

signal round_over(winner: String)    # "p1", "p2", or "draw"
signal match_over(winner: String)

# ─── Nodes ───────────────────────────────────────────────────────────────────

@onready var fighter_p1: CharacterBody2D = $FighterP1
@onready var fighter_p2: CharacterBody2D = $FighterP2
@onready var timer_label: Label = $HUD/TimerLabel
@onready var round_label: Label = $HUD/RoundLabel
@onready var announce_label: Label = $HUD/AnnounceLabel
@onready var fight_timer: Timer = $FightTimer
@onready var p1_hp_bar: ProgressBar = $HUD/P1HPBar
@onready var p2_hp_bar: ProgressBar = $HUD/P2HPBar
@onready var p1_round_icons: HBoxContainer = $HUD/P1RoundIcons
@onready var p2_round_icons: HBoxContainer = $HUD/P2RoundIcons

# ─── State ───────────────────────────────────────────────────────────────────

var p1_wins: int = 0
var p2_wins: int = 0
var current_round: int = 1
var match_running: bool = false
var time_remaining: float = 0.0

const SPAWN_P1 := Vector2(250, 400)
const SPAWN_P2 := Vector2(1030, 400)

func _ready() -> void:
	fighter_p1.health_changed.connect(func(hp, mx): _update_hp_bar(p1_hp_bar, hp, mx))
	fighter_p2.health_changed.connect(func(hp, mx): _update_hp_bar(p2_hp_bar, hp, mx))
	fighter_p1.fighter_died.connect(func(_f): _end_round("p2"))
	fighter_p2.fighter_died.connect(func(_f): _end_round("p1"))
	_start_round()

func _process(delta: float) -> void:
	if not match_running:
		return
	# Timer countdown
	var cfg_timer = GameManager.vs_timer
	if cfg_timer != GameManager.TimerSetting.INFINITE:
		time_remaining -= delta
		timer_label.text = str(max(0, int(time_remaining)))
		if time_remaining <= 0:
			_handle_time_up()
	else:
		timer_label.text = "∞"

# ─── Round Flow ──────────────────────────────────────────────────────────────

func _start_round() -> void:
	match_running = false
	round_label.text = "Round %d" % current_round
	_update_hp_bar(p1_hp_bar, fighter_p1.max_health, fighter_p1.max_health)
	_update_hp_bar(p2_hp_bar, fighter_p2.max_health, fighter_p2.max_health)
	fighter_p1.reset_for_round(SPAWN_P1)
	fighter_p2.reset_for_round(SPAWN_P2)
	time_remaining = GameManager.vs_timer if GameManager.vs_timer > 0 else 0

	await _show_announce("Round %d" % current_round, 1.0)
	await _show_announce("FIGHT!", 0.6)
	match_running = true

func _end_round(winner: String) -> void:
	match_running = false
	round_over.emit(winner)

	if winner == "p1":
		p1_wins += 1
		_mark_win_icon(p1_round_icons, p1_wins)
		await _show_announce("Player 1 Wins!", 1.5)
	elif winner == "p2":
		p2_wins += 1
		_mark_win_icon(p2_round_icons, p2_wins)
		await _show_announce("Player 2 Wins!", 1.5)
	else:
		await _show_announce("Draw!", 1.5)

	var needed: int = GameManager.vs_round_count
	if p1_wins > needed / 2 or p2_wins > needed / 2 or current_round >= needed:
		_end_match()
	else:
		current_round += 1
		await get_tree().create_timer(1.0).timeout
		_start_round()

func _handle_time_up() -> void:
	match_running = false
	if fighter_p1.current_health > fighter_p2.current_health:
		_end_round("p1")
	elif fighter_p2.current_health > fighter_p1.current_health:
		_end_round("p2")
	else:
		_end_round("draw")

func _end_match() -> void:
	var overall_winner := "p1" if p1_wins > p2_wins else "p2"
	match_over.emit(overall_winner)
	var name_str := "Player 1" if overall_winner == "p1" else "Player 2"
	await _show_announce(name_str + " Wins the Match!", 2.5)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/VSResultScreen.tscn")

# ─── Helpers ─────────────────────────────────────────────────────────────────

func _update_hp_bar(bar: ProgressBar, hp: int, mx: int) -> void:
	bar.max_value = mx
	bar.value = hp

func _mark_win_icon(container: HBoxContainer, wins: int) -> void:
	var children := container.get_children()
	if wins - 1 < children.size():
		children[wins - 1].modulate = Color.YELLOW

func _show_announce(text: String, duration: float) -> void:
	announce_label.text = text
	announce_label.visible = true
	await get_tree().create_timer(duration).timeout
	announce_label.visible = false
