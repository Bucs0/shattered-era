## LevelMusashi.gd
## Sekigahara, Japan — Level 3 of Story Mode.
## Ronin samurai waves + boss fight vs Musashi Miyamoto.
extends Node2D

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var spawn_points: Node2D = $SpawnPoints
@onready var boss_spawn: Marker2D = $BossSpawn
@onready var dialogue_box: Control = $DialogueBox
@onready var decision_screen: CanvasLayer = $DecisionScreen

@export var ronin_scene: PackedScene
@export var archer_scene: PackedScene
@export var boss_musashi_scene: PackedScene

var enemies_alive: int = 0
var wave_index: int = 0
var waves: Array = [
	[{ "scene_key": "ronin", "count": 3 }],
	[{ "scene_key": "ronin", "count": 2 }, { "scene_key": "archer", "count": 2 }],
	[{ "scene_key": "ronin", "count": 4 }],
]

func _ready() -> void:
	player.player_died.connect(_on_player_died)
	player.health_changed.connect(hud.update_player_hp)
	_play_opening_dialogue()

func _play_opening_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"*The boat arrives at the misty shores of Sekigahara.*",
		"Mitchell: \"The signal is stronger here. The Fission Orb must be nearby.\"",
		"Lapu-Lapu: \"These warriors… they move like the wind.\"",
		"*Ronin samurai surround the group!*",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	_start_wave(0)

func _get_scene(key: String) -> PackedScene:
	match key:
		"ronin": return ronin_scene
		"archer": return archer_scene
	return null

func _start_wave(idx: int) -> void:
	wave_index = idx
	if idx >= waves.size():
		_spawn_boss()
		return
	enemies_alive = 0
	$HUD/WaveLabel.text = "Wave %d / %d" % [idx + 1, waves.size()]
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
	hud.set_objective("Defeat the samurai! (%d remaining)" % enemies_alive)

func _on_enemy_died(_e: Node) -> void:
	enemies_alive -= 1
	hud.set_objective("Defeat the samurai! (%d remaining)" % enemies_alive)
	if enemies_alive <= 0:
		await get_tree().create_timer(1.0).timeout
		_start_wave(wave_index + 1)

func _spawn_boss() -> void:
	$HUD/WaveLabel.text = "BOSS"
	hud.set_objective("Face Musashi Miyamoto — the Sword Saint!")
	_show_pre_boss_dialogue()

func _show_pre_boss_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"*A lone figure emerges from the fog, holding two swords.*",
		"Musashi: \"I have cut down sixty men. Your strange power intrigues me.\"",
		"Musashi: \"Let us see if your fists can best the Niten Ichi-ryu.\"",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	if boss_musashi_scene:
		var boss: Node = boss_musashi_scene.instantiate()
		enemy_container.add_child(boss)
		boss.global_position = boss_spawn.global_position
		boss.boss_defeated.connect(_on_boss_defeated)

func _on_boss_defeated(_name: String) -> void:
	decision_screen.visible = true

func _on_decision_spare_pressed() -> void:
	decision_screen.visible = false
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Musashi sheathes his swords slowly, eyes never leaving Mitchell.",
		"Musashi: \"In sixty duels, none has moved like you. I would walk this road with you.\"",
		"Musashi Miyamoto has joined your party!",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.8).timeout
	dialogue_box.visible = false
	GameManager.add_companion("musashi")
	GameManager.go_to_next_level()

func _on_decision_kill_pressed() -> void:
	decision_screen.visible = false
	GameManager.go_to_next_level()

func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")
