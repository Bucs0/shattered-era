## LevelBlackbeard.gd
## Flying Dutchman (ocean) — Level 2 of Story Mode.
## 7 pirates then boss fight vs Blackbeard.
extends Node2D

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var spawn_points: Node2D = $SpawnPoints
@onready var boss_spawn: Marker2D = $BossSpawn
@onready var dialogue_box: Control = $DialogueBox
@onready var decision_screen: CanvasLayer = $DecisionScreen

@export var pirate_scene: PackedScene
@export var boss_blackbeard_scene: PackedScene

var enemies_alive: int = 0
var wave_done: bool = false

func _ready() -> void:
	player.player_died.connect(_on_player_died)
	player.health_changed.connect(hud.update_player_hp)
	_play_opening_dialogue()

func _play_opening_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Lapu-Lapu: \"What would happen if you failed to retrieve the machine?\"",
		"Mitchell: \"Our world will be destroyed. Reality of each year will be shattered — past, present and future.\"",
		"*A pirate ship emerges from the mist...*",
		"Pirate: \"Hand over yer belongings and food, or feed the sharks!\"",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	_spawn_pirates()

func _spawn_pirates() -> void:
	hud.set_objective("Defeat the 7 pirates!")
	$HUD/WaveLabel.text = "Pirates!"
	enemies_alive = 0
	var spawn_nodes: Array = spawn_points.get_children()
	for i in range(7):
		if pirate_scene == null:
			break
		var pirate: Node = pirate_scene.instantiate()
		enemy_container.add_child(pirate)
		pirate.global_position = spawn_nodes[i % spawn_nodes.size()].global_position
		pirate.enemy_died.connect(_on_pirate_died)
		enemies_alive += 1

func _on_pirate_died(_enemy: Node) -> void:
	enemies_alive -= 1
	$HUD/WaveLabel.text = "Pirates remaining: %d" % enemies_alive
	if enemies_alive <= 0 and not wave_done:
		wave_done = true
		await get_tree().create_timer(1.0).timeout
		_spawn_boss()

func _spawn_boss() -> void:
	$HUD/WaveLabel.text = "BOSS"
	hud.set_objective("Defeat Blackbeard, Captain of the Flying Dutchman!")
	if boss_blackbeard_scene:
		var boss: Node = boss_blackbeard_scene.instantiate()
		enemy_container.add_child(boss)
		boss.global_position = boss_spawn.global_position
		boss.boss_defeated.connect(_on_boss_defeated)

func _on_boss_defeated(_name: String) -> void:
	decision_screen.visible = true

func _on_decision_spare_pressed() -> void:
	decision_screen.visible = false
	dialogue_box.visible = true
	$DialogueBox/DialogueLabel.text = "Blackbeard: \"Ye've bested the most feared captain of the seas. I'll sail ye to where ye need to go.\""
	await get_tree().create_timer(3.0).timeout
	dialogue_box.visible = false
	GameManager.add_companion("blackbeard")
	GameManager.go_to_next_level()

func _on_decision_kill_pressed() -> void:
	decision_screen.visible = false
	GameManager.go_to_next_level()

func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")
