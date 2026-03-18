## Pirate.gd
## Flying Dutchman pirate — aggressive, mid HP, uses a cutlass swipe combo.
extends "res://scripts/enemies/EnemyBase.gd"

var combo_step: int = 0

func _ready() -> void:
	max_health     = 45
	move_speed     = 85.0
	attack_damage  = 12
	attack_range   = 65.0
	detection_range = 260.0
	attack_cooldown_time = 0.9
	super._ready()

# Override attack to do a 2-hit combo
func _do_attack() -> void:
	anim.play("attack")
	attack_timer.start(attack_cooldown_time)
	combo_step = 0
	_swing()

func _swing() -> void:
	await get_tree().create_timer(0.15).timeout
	if target and is_instance_valid(target):
		var dist: float = global_position.distance_to(target.global_position)
		if dist <= attack_range and target.has_method("take_damage"):
			target.take_damage(attack_damage)
	combo_step += 1
	if combo_step < 2:
		await get_tree().create_timer(0.25).timeout
		_swing()
