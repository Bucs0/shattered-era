## FighterBlackbeard.gd
## VS Mode fighter: Blackbeard — Captain of the Flying Dutchman.
## Playstyle: Mid-range brawler. Pistol shot projectile, smoke dash escape.
extends "res://scripts/characters/FighterBase.gd"

@export var bullet_scene: PackedScene

func _ready() -> void:
	character_name = "Blackbeard"
	max_health     = 240
	move_speed     = 215.0
	jump_force     = -490.0
	light_damage   = 15
	heavy_damage   = 30
	special_damage = 52
	super._ready()
	add_to_group("p%d" % player_index)

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	anim.play("pistol_shot")
	$AttackCooldown.start(1.0)

	await get_tree().create_timer(0.2).timeout

	if bullet_scene:
		var bullet: Node = bullet_scene.instantiate()
		get_parent().add_child(bullet)
		bullet.global_position = global_position + Vector2(45 if facing_right else -45, -15)
		var dir := Vector2(1.0 if facing_right else -1.0, 0.0)
		if bullet.has_method("launch"):
			bullet.launch(dir, special_damage)
	else:
		# Fallback: hitscan
		for body in $SpecialArea.get_overlapping_bodies():
			if _is_valid_target(body):
				body.take_damage(special_damage)

	await get_tree().create_timer(0.4).timeout
	is_attacking = false
