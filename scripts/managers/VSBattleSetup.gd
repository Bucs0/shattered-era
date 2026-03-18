## VSBattleSetup.gd
## Attach to VSBattle.tscn root.
## Loads the fighters chosen in VSCharacterSelect, instances them,
## then hands control to VSManager.
extends Node2D

@onready var fighter_p1_slot: Node2D = $FighterP1
@onready var fighter_p2_slot: Node2D = $FighterP2
@onready var vs_manager: Node = $VSManager

const SPAWN_P1 := Vector2(250, 580)
const SPAWN_P2 := Vector2(1030, 580)

func _ready() -> void:
	var p1_path: String = GameManager.get_meta("p1_fighter_scene", "res://scenes/characters/FighterMitchell.tscn")
	var p2_path: String = GameManager.get_meta("p2_fighter_scene", "res://scenes/characters/FighterLapuLapu.tscn")

	var p1_scene: PackedScene = load(p1_path)
	var p2_scene: PackedScene = load(p2_path)

	if p1_scene:
		var f1: CharacterBody2D = p1_scene.instantiate()
		f1.player_index = 1
		f1.global_position = SPAWN_P1
		f1.add_to_group("p1")
		fighter_p1_slot.add_child(f1)

	if p2_scene:
		var f2: CharacterBody2D = p2_scene.instantiate()
		f2.player_index = 2
		f2.global_position = SPAWN_P2
		f2.add_to_group("p2")
		fighter_p2_slot.add_child(f2)

	# Connect special meter bars to fighters
	_wire_special_bars()

func _wire_special_bars() -> void:
	var p1_fighters := get_tree().get_nodes_in_group("p1")
	var p2_fighters := get_tree().get_nodes_in_group("p2")
	var p1_bar: ProgressBar = $HUD/P1SpecialBar
	var p2_bar: ProgressBar = $HUD/P2SpecialBar

	if p1_fighters.size() > 0 and p1_bar:
		var f1 := p1_fighters[0]
		# Poll special meter in process since it's a plain float, not a signal
		set_meta("_f1", f1)
		set_meta("_p1bar", p1_bar)

	if p2_fighters.size() > 0 and p2_bar:
		set_meta("_f2", p2_fighters[0])
		set_meta("_p2bar", p2_bar)

func _process(_delta: float) -> void:
	if has_meta("_f1") and has_meta("_p1bar"):
		var f = get_meta("_f1")
		var b = get_meta("_p1bar")
		if is_instance_valid(f) and b:
			b.value = f.special_meter

	if has_meta("_f2") and has_meta("_p2bar"):
		var f = get_meta("_f2")
		var b = get_meta("_p2bar")
		if is_instance_valid(f) and b:
			b.value = f.special_meter
