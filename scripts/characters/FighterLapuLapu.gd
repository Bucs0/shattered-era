## FighterLapuLapu.gd
## VS Mode fighter: Lapu-Lapu.
## Playstyle: Fast and aggressive, leap attacks, war cry buff.
extends "res://scripts/characters/FighterBase.gd"

func _ready() -> void:
	character_name  = "Lapu-Lapu"
	max_health      = 220
	move_speed      = 260.0
	jump_force      = -570.0
	light_damage    = 13
	heavy_damage    = 27
	special_damage  = 50
	super._ready()
	add_to_group("p%d" % player_index)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("war_leap")
	$AttackCooldown.start(1.0)

	# Leap toward opponent
	if player_index == 1:
		var targets := get_tree().get_nodes_in_group("p2")
		if targets.size() > 0:
			var dir := sign(targets[0].global_position.x - global_position.x)
			velocity.x = dir * 700.0
			velocity.y = -380.0
	else:
		var targets := get_tree().get_nodes_in_group("p1")
		if targets.size() > 0:
			var dir := sign(targets[0].global_position.x - global_position.x)
			velocity.x = dir * 700.0
			velocity.y = -380.0

	await get_tree().create_timer(0.35).timeout
	for body in $SpecialArea.get_overlapping_bodies():
		if _is_valid_target(body):
			body.take_damage(special_damage)

	await get_tree().create_timer(0.25).timeout
	is_attacking = false
