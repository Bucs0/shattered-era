## FighterMitchell.gd
## VS Mode fighter: Mitchell Cassidy — the Time-Displaced Scientist.
## Playstyle: All-rounder. Fission burst special. Medium stats across the board.
extends "res://scripts/characters/FighterBase.gd"

func _ready() -> void:
	character_name = "Mitchell Cassidy"
	max_health     = 230
	move_speed     = 235.0
	jump_force     = -530.0
	light_damage   = 14
	heavy_damage   = 28
	special_damage = 55
	super._ready()
	add_to_group("p%d" % player_index)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("fission_burst")
	$AttackCooldown.start(1.0)

	# Short-range AoE burst in all directions
	await get_tree().create_timer(0.2).timeout
	for body in $SpecialArea.get_overlapping_bodies():
		if _is_valid_target(body):
			body.take_damage(special_damage)
			if body.has_method("apply_knockback"):
				var dir: Vector2 = (body.global_position - global_position).normalized()
				body.apply_knockback(dir * 420)

	await get_tree().create_timer(0.4).timeout
	is_attacking = false
