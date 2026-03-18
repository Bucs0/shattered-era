## FighterVictor.gd
## VS Mode fighter: Victor Mortis — the Mad Scientist.
## Playstyle: Tricky/zoner. Teleport, orbital shards, energy blast. Low HP, high damage.
extends "res://scripts/characters/FighterBase.gd"

@export var energy_blast_scene: PackedScene
var shard_active: bool = false

func _ready() -> void:
	character_name = "Victor Mortis"
	max_health     = 190
	move_speed     = 220.0
	jump_force     = -520.0
	light_damage   = 16
	heavy_damage   = 33
	special_damage = 65
	super._ready()
	add_to_group("p%d" % player_index)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true

	# Alternate between teleport and energy blast
	if shard_active:
		await _energy_blast()
	else:
		await _teleport_strike()
	shard_active = !shard_active

	$AttackCooldown.start(1.1)
	is_attacking = false

func _energy_blast() -> void:
	anim.play("energy_blast")
	await get_tree().create_timer(0.2).timeout
	if energy_blast_scene:
		var blast: Node = energy_blast_scene.instantiate()
		get_parent().add_child(blast)
		blast.global_position = global_position + Vector2(40 if facing_right else -40, -10)
		var dir := Vector2(1.0 if facing_right else -1.0, 0.0)
		if blast.has_method("launch"):
			blast.launch(dir, special_damage)
	else:
		for body in $SpecialArea.get_overlapping_bodies():
			if _is_valid_target(body):
				body.take_damage(special_damage)
	await get_tree().create_timer(0.4).timeout

func _teleport_strike() -> void:
	anim.play("teleport_out")
	await get_tree().create_timer(0.25).timeout

	# Teleport behind opponent
	var opp_group := "p2" if player_index == 1 else "p1"
	var opponents := get_tree().get_nodes_in_group(opp_group)
	if opponents.size() > 0:
		var opp := opponents[0]
		var offset := -70.0 if opp.global_position.x > global_position.x else 70.0
		global_position = opp.global_position + Vector2(offset, 0)

	anim.play("teleport_in")
	await get_tree().create_timer(0.15).timeout

	# Immediate strike
	for body in $AttackHeavyArea.get_overlapping_bodies():
		if _is_valid_target(body):
			body.take_damage(special_damage)
	await get_tree().create_timer(0.2).timeout
