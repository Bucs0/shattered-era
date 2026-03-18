## FighterCaesar.gd
## VS Mode fighter: Julius Caesar — Dictator of Rome.
## Playstyle: Tanky brawler. Shield bash stun, formation charge special. High HP.
extends "res://scripts/characters/FighterBase.gd"

func _ready() -> void:
	character_name = "Julius Caesar"
	max_health     = 270
	move_speed     = 195.0
	jump_force     = -480.0
	light_damage   = 14
	heavy_damage   = 29
	special_damage = 54
	super._ready()
	add_to_group("p%d" % player_index)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("formation_charge")
	$AttackCooldown.start(1.2)

	# Shield rush — charge across the screen
	var dir := 1.0 if facing_right else -1.0
	velocity.x = dir * 700.0

	# Damage window during charge
	await get_tree().create_timer(0.1).timeout
	for body in $SpecialArea.get_overlapping_bodies():
		if _is_valid_target(body):
			body.take_damage(special_damage)
			# Stun effect via slow
			if body.has_method("apply_slow"):
				body.apply_slow(0.0, 0.6)

	await get_tree().create_timer(0.25).timeout
	velocity.x = 0.0
	await get_tree().create_timer(0.25).timeout
	is_attacking = false

# Caesar's block absorbs 35% instead of the default 20%
func take_damage(amount: int) -> void:
	if Input.is_action_pressed(input_block):
		amount = int(amount * 0.65)
	else:
		pass
	# Call grandparent logic manually since we override block value
	if is_dead or is_hurt:
		return
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	_gain_special(8.0)
	if current_health <= 0:
		_die()
		return
	is_hurt = true
	anim.play("hurt")
	velocity.y = -120.0
	velocity.x = (-1.0 if facing_right else 1.0) * 180.0
	$HurtTimer.start(0.35)
