## LevelBase.gd
## Attach to every Story Mode level scene.
## Manages enemy waves, objective tracking, boss trigger, and decision screens.
extends Node2D

# ─── Signals ─────────────────────────────────────────────────────────────────

signal level_complete
signal level_failed

# ─── Export ──────────────────────────────────────────────────────────────────

@export var level_name: String = "Level"
@export var boss_scene: PackedScene      ## Assign in the Inspector

# ─── Nodes ───────────────────────────────────────────────────────────────────

@onready var player: CharacterBody2D = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var spawn_points: Node2D = $SpawnPoints
@onready var boss_spawn: Marker2D = $BossSpawn
@onready var objective_label: Label = $HUD/ObjectiveLabel
@onready var wave_label: Label = $HUD/WaveLabel
@onready var decision_screen: CanvasLayer = $DecisionScreen    ## Optional
@onready var intro_cutscene: AnimationPlayer = $IntroCutscene  ## Optional

# ─── Wave Data ───────────────────────────────────────────────────────────────

## Define waves: each wave is an Array of Dictionaries: { scene, count, type }
## Set this in each child level script or the Inspector.
var waves: Array = []
var current_wave: int = 0
var enemies_alive: int = 0
var boss_spawned: bool = false

# ─── Objective ───────────────────────────────────────────────────────────────

var objective: String = "Defeat all enemies"

func _ready() -> void:
	if player:
		player.player_died.connect(_on_player_died)
	if intro_cutscene:
		intro_cutscene.play("intro")
		await intro_cutscene.animation_finished
	_start_wave(0)

# ─── Wave System ─────────────────────────────────────────────────────────────

func _start_wave(wave_index: int) -> void:
	current_wave = wave_index
	if wave_index >= waves.size():
		_spawn_boss()
		return

	var wave_data: Array = waves[wave_index]
	enemies_alive = 0
	wave_label.text = "Wave %d / %d" % [wave_index + 1, waves.size()]

	for spawn_info in wave_data:
		var enemy_scene: PackedScene = spawn_info["scene"]
		var count: int = spawn_info.get("count", 1)
		var spawn_nodes: Array = spawn_points.get_children()

		for i in range(count):
			var enemy: Node = enemy_scene.instantiate()
			var sp: Node2D = spawn_nodes[i % spawn_nodes.size()]
			enemy_container.add_child(enemy)
			enemy.global_position = sp.global_position
			enemy.enemy_died.connect(_on_enemy_died)
			enemies_alive += 1

func _on_enemy_died(_enemy: Node) -> void:
	enemies_alive -= 1
	if enemies_alive <= 0:
		await get_tree().create_timer(0.8).timeout
		_start_wave(current_wave + 1)

# ─── Boss ────────────────────────────────────────────────────────────────────

func _spawn_boss() -> void:
	if boss_scene == null:
		_complete_level()
		return
	boss_spawned = true
	wave_label.text = "BOSS"
	var boss: Node = boss_scene.instantiate()
	enemy_container.add_child(boss)
	if boss_spawn:
		boss.global_position = boss_spawn.global_position
	boss.boss_defeated.connect(_on_boss_defeated)

func _on_boss_defeated(name: String) -> void:
	await get_tree().create_timer(0.5).timeout
	if decision_screen:
		decision_screen.visible = true
	else:
		_complete_level()

# ─── Decisions (Kill / Spare) ────────────────────────────────────────────────

func _on_decision_spare() -> void:
	if decision_screen:
		decision_screen.visible = false
	_complete_level()

func _on_decision_kill() -> void:
	# Trigger game over / bad ending
	if decision_screen:
		decision_screen.visible = false
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")

# ─── Level State ─────────────────────────────────────────────────────────────

func _complete_level() -> void:
	level_complete.emit()
	await get_tree().create_timer(1.5).timeout
	GameManager.go_to_next_level()

func _on_player_died() -> void:
	level_failed.emit()
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")

func set_objective(text: String) -> void:
	objective = text
	if objective_label:
		objective_label.text = "Objective: " + text
