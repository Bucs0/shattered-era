## FighterKingArthur.gd
## VS Mode + Story playable fighter: King Arthur.
## Playstyle: Defensive/tanky, Excalibur beam special, high HP.
extends "res://scripts/characters/FighterBase.gd"

func _ready() -> void:
	character_name  = "King Arthur"
	max_health      = 260
	move_speed      = 200.0
	jump_force      = -500.0
	light_damage    = 14
	heavy_damage    = 28
	special_damage  = 55
	super._ready()
	add_to_group("p%d" % player_index)

# ─── Special: Excalibur Beam ─────────────────────────────────────────────────

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("excalibur_beam")
	$AttackCooldown.start(1.2)

	await get_tree().create_timer(0.25).timeout

	# Long-range beam — hit anything in front
	for body in $SpecialArea.get_overlapping_bodies():
		if _is_valid_target(body):
			body.take_damage(special_damage)
			if body.has_method("apply_knockback"):
				var dir := Vector2(1.0 if facing_right else -1.0, -0.3).normalized()
				body.apply_knockback(dir * 500)

	await get_tree().create_timer(0.5).timeout
	is_attacking = false
