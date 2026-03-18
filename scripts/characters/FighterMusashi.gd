## FighterMusashi.gd
## VS Mode fighter: Musashi Miyamoto — Sword Saint.
## Playstyle: Counter-heavy. Parry stance and iaido dash. High damage, lower HP.
extends "res://scripts/characters/FighterBase.gd"

var parry_active: bool = false

func _ready() -> void:
	character_name = "Musashi Miyamoto"
	max_health     = 200
	move_speed     = 250.0
	jump_force     = -540.0
	light_damage   = 16
	heavy_damage   = 32
	special_damage = 60
	super._ready()
	add_to_group("p%d" % player_index)

func _handle_actions() -> void:
	# Block input also activates parry stance for Musashi
	if Input.is_action_just_pressed(input_block):
		_activate_parry()
		return
	super._handle_actions()

func _activate_parry() -> void:
	parry_active = true
	anim.play("parry_stance")
	await get_tree().create_timer(0.5).timeout
	parry_active = false

func take_damage(amount: int) -> void:
	if parry_active:
		parry_active = false
		anim.play("parry_counter")
		# Deal damage back to attacker
		var group_name := "p2" if player_index == 1 else "p1"
		for body in get_tree().get_nodes_in_group(group_name):
			if body.has_method("take_damage"):
				body.take_damage(int(amount * 0.75))
		return
	super.take_damage(amount)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("iaido_dash")
	$AttackCooldown.start(1.1)

	var dir := 1.0 if facing_right else -1.0
	velocity.x = dir * 900.0

	await get_tree().create_timer(0.12).timeout
	for body in $SpecialArea.get_overlapping_bodies():
		if _is_valid_target(body):
			body.take_damage(special_damage)

	velocity.x = 0.0
	await get_tree().create_timer(0.3).timeout
	is_attacking = false
