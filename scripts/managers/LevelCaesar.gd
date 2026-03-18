## LevelCaesar.gd
## Roman Coliseum — Level 4 of Story Mode.
## Roman legionnaire waves + boss fight vs Julius Caesar.
extends Node2D

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var spawn_points: Node2D = $SpawnPoints
@onready var boss_spawn: Marker2D = $BossSpawn
@onready var dialogue_box: Control = $DialogueBox
@onready var decision_screen: CanvasLayer = $DecisionScreen
@onready var crowd_cheer_sfx: AudioStreamPlayer = $CrowdCheerSFX

@export var legionnaire_scene: PackedScene
@export var gladiator_scene: PackedScene
@export var boss_caesar_scene: PackedScene

var enemies_alive: int = 0
var wave_index: int = 0
var waves: Array = [
	[{ "scene_key": "legionnaire", "count": 4 }],
	[{ "scene_key": "gladiator", "count": 3 }],
	[{ "scene_key": "legionnaire", "count": 2 }, { "scene_key": "gladiator", "count": 3 }],
]

func _ready() -> void:
	player.player_died.connect(_on_player_died)
	player.health_changed.connect(hud.update_player_hp)
	_play_opening_dialogue()

func _play_opening_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"*The group arrives in Ancient Rome. The roar of the Coliseum shakes the ground.*",
		"Caesar (from balcony): \"A new challenger has entered my arena. Curious attire for a warrior.\"",
		"Caesar: \"Entertain me, stranger — if you survive my legions, we shall speak!\"",
		"*The crowd erupts. The gates open.*",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	if crowd_cheer_sfx:
		crowd_cheer_sfx.play()
	_start_wave(0)

func _get_scene(key: String) -> PackedScene:
	match key:
		"legionnaire": return legionnaire_scene
		"gladiator": return gladiator_scene
	return null

func _start_wave(idx: int) -> void:
	wave_index = idx
	if idx >= waves.size():
		_spawn_boss()
		return
	enemies_alive = 0
	$HUD/WaveLabel.text = "Round %d of the Coliseum!" % [idx + 1]
	var spawn_nodes: Array = spawn_points.get_children()
	for group in waves[idx]:
		var scene: PackedScene = _get_scene(group["scene_key"])
		if scene == null: continue
		for i in range(group.get("count", 1)):
			var enemy: Node = scene.instantiate()
			enemy_container.add_child(enemy)
			enemy.global_position = spawn_nodes[enemies_alive % spawn_nodes.size()].global_position
			enemy.enemy_died.connect(_on_enemy_died)
			enemies_alive += 1
	hud.set_objective("Survive the arena! (%d fighters)" % enemies_alive)

func _on_enemy_died(_e: Node) -> void:
	enemies_alive -= 1
	hud.set_objective("Survive the arena! (%d remaining)" % enemies_alive)
	if enemies_alive <= 0:
		await get_tree().create_timer(1.0).timeout
		_start_wave(wave_index + 1)

func _spawn_boss() -> void:
	$HUD/WaveLabel.text = "BOSS"
	hud.set_objective("Defeat Caesar — Dictator of Rome!")
	_show_pre_boss_dialogue()

func _show_pre_boss_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Caesar descends from the balcony, donning his armour.",
		"Caesar: \"Remarkable. My best men, bested. I shall finish this myself.\"",
		"Caesar: \"Veni, vidi… let us see if you conquer.\"",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	if boss_caesar_scene:
		var boss: Node = boss_caesar_scene.instantiate()
		enemy_container.add_child(boss)
		boss.global_position = boss_spawn.global_position
		boss.boss_defeated.connect(_on_boss_defeated)

func _on_boss_defeated(_name: String) -> void:
	decision_screen.visible = true

func _on_decision_spare_pressed() -> void:
	decision_screen.visible = false
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Caesar looks up, blood on his lip, and laughs.",
		"Caesar: \"I have never been bested in the arena. You have earned Rome's alliance.\"",
		"Julius Caesar has joined your party!",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.8).timeout
	dialogue_box.visible = false
	GameManager.add_companion("caesar")
	GameManager.go_to_next_level()

func _on_decision_kill_pressed() -> void:
	decision_screen.visible = false
	GameManager.go_to_next_level()

func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")
