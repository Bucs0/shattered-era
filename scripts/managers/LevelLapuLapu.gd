## LevelLapuLapu.gd
## Mactan Island — Level 1 of Story Mode.
## Waves of spear & shield warriors, then boss fight vs Lapu-Lapu with Kill/Spare decision.
extends Node2D

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var spawn_points: Node2D = $SpawnPoints
@onready var boss_spawn: Marker2D = $BossSpawn
@onready var decision_screen: CanvasLayer = $DecisionScreen
@onready var wave_label: Label = $HUD/WaveLabel
@onready var objective_label: Label = $HUD/ObjectiveLabel
@onready var dialogue_box: Control = $DialogueBox

# Preload enemy scenes
@export var spear_soldier_scene: PackedScene
@export var shield_soldier_scene: PackedScene
@export var boss_lapu_lapu_scene: PackedScene

var wave_index: int = 0
var enemies_alive: int = 0

# Wave definitions — matches the game doc exactly
var waves: Array = [
	# Wave 1: 3–4 spear soldiers
	[{ "scene_key": "spear", "count": 3 }],
	# Wave 2: 3–4 shield soldiers
	[{ "scene_key": "shield", "count": 4 }],
	# Wave 3: 2 spear + 2 shield (mixed)
	[{ "scene_key": "spear", "count": 2 }, { "scene_key": "shield", "count": 2 }],
]

func _ready() -> void:
	player.player_died.connect(_on_player_died)
	player.health_changed.connect(hud.update_player_hp)
	hud.set_objective("Find someone for help")
	await get_tree().create_timer(1.0).timeout
	_start_wave(0)

func _get_scene(key: String) -> PackedScene:
	match key:
		"spear": return spear_soldier_scene
		"shield": return shield_soldier_scene
	return null

func _start_wave(idx: int) -> void:
	wave_index = idx
	if idx >= waves.size():
		_spawn_boss()
		return

	enemies_alive = 0
	wave_label.text = "Wave %d / %d" % [idx + 1, waves.size()]

	var wave_data: Array = waves[idx]
	var spawn_nodes: Array = spawn_points.get_children()

	for group in wave_data:
		var scene: PackedScene = _get_scene(group["scene_key"])
		if scene == null:
			continue
		var count: int = group.get("count", 1)
		for i in range(count):
			var enemy: Node = scene.instantiate()
			enemy_container.add_child(enemy)
			var sp: Node2D = spawn_nodes[enemies_alive % spawn_nodes.size()]
			enemy.global_position = sp.global_position
			enemy.enemy_died.connect(_on_enemy_died)
			enemies_alive += 1

	# Update objective text per wave
	match idx:
		0: hud.set_objective("Fight and escape! (%d enemies)" % enemies_alive)
		1: hud.set_objective("Fight the shield warriors! (%d enemies)" % enemies_alive)
		2: hud.set_objective("Defeat the mixed patrol! (%d enemies)" % enemies_alive)

func _on_enemy_died(_enemy: Node) -> void:
	enemies_alive -= 1
	if enemies_alive <= 0:
		await get_tree().create_timer(1.0).timeout
		_start_wave(wave_index + 1)

func _spawn_boss() -> void:
	wave_label.text = "BOSS"
	hud.set_objective("Defeat Lapu-Lapu to prove you are not an enemy")
	_show_dialogue_pre_boss()

func _show_dialogue_pre_boss() -> void:
	# Play the dialogue scene before boss spawns
	# Simple implementation: just a timed text display
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Lapu-Lapu: \"You are an outsider! Only an enemy would dress in such a way!\"",
		"Mitchell: \"I am not your enemy! I am a traveler, lost and seeking a way home.\"",
		"Lapu-Lapu: *strikes with a sudden kick* \"Prove it in combat!\"",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false

	# Now spawn the boss
	if boss_lapu_lapu_scene:
		var boss: Node = boss_lapu_lapu_scene.instantiate()
		enemy_container.add_child(boss)
		boss.global_position = boss_spawn.global_position
		boss.boss_defeated.connect(_on_boss_defeated)

func _on_boss_defeated(_name: String) -> void:
	decision_screen.visible = true

func _on_decision_spare_pressed() -> void:
	decision_screen.visible = false
	_play_spare_dialogue()

func _play_spare_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Mitchell releases his grip and steps back, hands raised in peace.",
		"Lapu-Lapu: \"No spy fights with such honor. You are a stranger... but perhaps a sign from the ancestors.\"",
		"Lapu-Lapu has joined your party!",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.8).timeout
	dialogue_box.visible = false
	GameManager.add_companion("lapu_lapu")
	await get_tree().create_timer(0.5).timeout
	GameManager.go_to_next_level()

func _on_decision_kill_pressed() -> void:
	decision_screen.visible = false
	$DialogueBox/DialogueLabel.text = "The whole village attacks! You are overwhelmed..."
	dialogue_box.visible = true
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")

func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")
