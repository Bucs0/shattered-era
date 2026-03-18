## FighterThutmose.gd
## VS Mode fighter: Thutmose III — Napoleon of Ancient Egypt.
## Playstyle: Range/zoner. Arrow volley at range, divine slam up close.
extends "res://scripts/characters/FighterBase.gd"

@export var arrow_scene: PackedScene

func _ready() -> void:
	character_name = "Thutmose III"
	max_health     = 230
	move_speed     = 210.0
	jump_force     = -510.0
	light_damage   = 13
	heavy_damage   = 27
	special_damage = 58
	super._ready()
	add_to_group("p%d" % player_index)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("arrow_volley")
	$AttackCooldown.start(1.1)

	# Fire 3 arrows
	for i in range(3):
		await get_tree().create_timer(0.1).timeout
		_fire_arrow(i - 1)

	await get_tree().create_timer(0.3).timeout
	is_attacking = false

func _fire_arrow(angle_offset: int) -> void:
	var target_group := "p2" if player_index == 1 else "p1"
	var targets := get_tree().get_nodes_in_group(target_group)

	if arrow_scene and targets.size() > 0:
		var arrow: Node = arrow_scene.instantiate()
		get_parent().add_child(arrow)
		arrow.global_position = global_position + Vector2(0, -30)
		var dir: Vector2 = (targets[0].global_position - global_position).normalized()
		dir = dir.rotated(deg_to_rad(angle_offset * 10.0))
		if arrow.has_method("launch"):
			arrow.launch(dir, int(special_damage / 3))
	else:
		# Fallback hitscan
		for body in $SpecialArea.get_overlapping_bodies():
			if _is_valid_target(body):
				body.take_damage(int(special_damage / 3))
