## LevelThutmose.gd
## Pyramid of Giza — Level 5 (Final Level) of Story Mode.
## Egyptian soldier waves + boss fight vs Thutmose III + Victor Mortis final confrontation.
extends Node2D

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var enemy_container: Node2D = $EnemyContainer
@onready var spawn_points: Node2D = $SpawnPoints
@onready var boss_spawn: Marker2D = $BossSpawn
@onready var victor_spawn: Marker2D = $VictorSpawn
@onready var dialogue_box: Control = $DialogueBox
@onready var decision_screen: CanvasLayer = $DecisionScreen
@onready var final_decision_screen: CanvasLayer = $FinalDecisionScreen

@export var egyptian_soldier_scene: PackedScene
@export var chariot_archer_scene: PackedScene
@export var boss_thutmose_scene: PackedScene
@export var boss_victor_scene: PackedScene

var enemies_alive: int = 0
var wave_index: int = 0
var thutmose_spared: bool = false

var waves: Array = [
	[{ "scene_key": "soldier", "count": 4 }],
	[{ "scene_key": "soldier", "count": 3 }, { "scene_key": "archer", "count": 2 }],
	[{ "scene_key": "soldier", "count": 5 }],
]

func _ready() -> void:
	player.player_died.connect(_on_player_died)
	player.health_changed.connect(hud.update_player_hp)
	_play_opening_dialogue()

func _play_opening_dialogue() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"*The desert sun blazes. The Great Pyramid looms ahead — and the signal pulses from within.*",
		"Mitchell: \"The Fission Orb is inside that pyramid. We're close.\"",
		"Lapu-Lapu: \"But the whole army stands between us and it.\"",
		"*Egyptian soldiers charge from the dunes!*",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	_start_wave(0)

func _get_scene(key: String) -> PackedScene:
	match key:
		"soldier": return egyptian_soldier_scene
		"archer": return chariot_archer_scene
	return null

func _start_wave(idx: int) -> void:
	wave_index = idx
	if idx >= waves.size():
		_spawn_thutmose()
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
	hud.set_objective("Fight through to the pyramid! (%d enemies)" % enemies_alive)

func _on_enemy_died(_e: Node) -> void:
	enemies_alive -= 1
	hud.set_objective("Fight through to the pyramid! (%d remaining)" % enemies_alive)
	if enemies_alive <= 0:
		await get_tree().create_timer(1.0).timeout
		_start_wave(wave_index + 1)

# ─── Thutmose Boss ───────────────────────────────────────────────────────────

func _spawn_thutmose() -> void:
	$HUD/WaveLabel.text = "BOSS"
	hud.set_objective("Face Thutmose III — Napoleon of Ancient Egypt!")
	_show_thutmose_intro()

func _show_thutmose_intro() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"*A commanding pharaoh blocks the pyramid entrance.*",
		"Thutmose: \"You have marched through my armies like a force of nature.\"",
		"Thutmose: \"The gods have sent you as a test. I shall answer it personally.\"",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.5).timeout
	dialogue_box.visible = false
	if boss_thutmose_scene:
		var boss: Node = boss_thutmose_scene.instantiate()
		enemy_container.add_child(boss)
		boss.global_position = boss_spawn.global_position
		boss.boss_defeated.connect(_on_thutmose_defeated)

func _on_thutmose_defeated(_name: String) -> void:
	decision_screen.visible = true

func _on_decision_spare_thutmose_pressed() -> void:
	thutmose_spared = true
	decision_screen.visible = false
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Thutmose rises slowly, dignity intact despite the loss.",
		"Thutmose: \"I have led seventeen campaigns without defeat. Until now.\"",
		"Thutmose: \"The gods favour you, traveler. My armies are yours.\"",
		"Thutmose III has joined your party!",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.8).timeout
	dialogue_box.visible = false
	GameManager.add_companion("thutmose")
	await get_tree().create_timer(0.5).timeout
	_trigger_victor_confrontation()

func _on_decision_kill_thutmose_pressed() -> void:
	decision_screen.visible = false
	await get_tree().create_timer(0.5).timeout
	_trigger_victor_confrontation()

# ─── Victor Mortis Final Boss ─────────────────────────────────────────────────

func _trigger_victor_confrontation() -> void:
	$HUD/WaveLabel.text = "FINAL BOSS"
	hud.set_objective("Stop Victor Mortis from destroying the timeline!")
	_show_victor_intro()

func _show_victor_intro() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"*Inside the pyramid — the Fission Orb pulses, levitating above the altar.*",
		"*Victor Mortis steps from the shadows, holding a remote detonator.*",
		"Victor: \"Mitchell. Always so noble. Always so… second.\"",
		"Victor: \"I've been here for months, using the Orb's power. This era is MINE now.\"",
		"Mitchell: \"Victor, if you destabilize the Orb here, reality itself fractures!\"",
		"Victor: \"Then it fractures in MY image! Come, old friend — fight me one last time.\"",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(2.8).timeout
	dialogue_box.visible = false
	if boss_victor_scene:
		var boss: Node = boss_victor_scene.instantiate()
		enemy_container.add_child(boss)
		boss.global_position = victor_spawn.global_position
		boss.boss_defeated.connect(_on_victor_defeated)

func _on_victor_defeated(_name: String) -> void:
	final_decision_screen.visible = true

func _on_final_decision_save_victor_pressed() -> void:
	final_decision_screen.visible = false
	_play_good_ending()

func _on_final_decision_let_fall_pressed() -> void:
	final_decision_screen.visible = false
	_play_neutral_ending()

func _play_good_ending() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Mitchell grabs Victor's hand before he falls into the collapsing energy core.",
		"Mitchell: \"It ends here, Victor. Not like this.\"",
		"*Together, they shut down the Fission Orb. The pyramid stabilizes.*",
		"Victor, staring at his old friend: \"…Why?\"",
		"Mitchell: \"Because that's what I do. I fix things.\"",
		"*The timeline seals. The warriors from across history fade home.*",
		"THE END — Good Ending",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(3.0).timeout
	dialogue_box.visible = false
	get_tree().change_scene_to_file("res://scenes/ui/EndingScreen.tscn")

func _play_neutral_ending() -> void:
	dialogue_box.visible = true
	var lines: Array[String] = [
		"Victor collapses into the energy core. A blinding flash.",
		"*The Fission Orb implodes — the timeline seals itself with a violent crack.*",
		"Mitchell stares at where his old friend once stood.",
		"Mitchell: \"It didn't have to end this way.\"",
		"THE END",
	]
	for line in lines:
		$DialogueBox/DialogueLabel.text = line
		await get_tree().create_timer(3.0).timeout
	dialogue_box.visible = false
	get_tree().change_scene_to_file("res://scenes/ui/EndingScreen.tscn")

func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file("res://scenes/ui/GameOver.tscn")
