## Gladiator.gd
## Roman coliseum gladiator — aggressive, net-throw ability slows player.
extends "res://scripts/enemies/EnemyBase.gd"

var net_cooldown: float = 0.0

func _ready() -> void:
	max_health     = 55
	move_speed     = 90.0
	attack_damage  = 15
	attack_range   = 62.0
	detection_range = 250.0
	attack_cooldown_time = 1.0
	super._ready()

func _physics_process(delta: float) -> void:
	net_cooldown -= delta
	# Occasionally throw a net to slow the player
	if state == State.CHASE and net_cooldown <= 0:
		var dist := global_position.distance_to(target.global_position) if target else 9999
		if dist < 160:
			_throw_net()
			net_cooldown = 5.0
	super._physics_process(delta)

func _throw_net() -> void:
	anim.play("net_throw")
	await get_tree().create_timer(0.2).timeout
	if target and is_instance_valid(target):
		if global_position.distance_to(target.global_position) < 160:
			# Slow the target for 1.5 seconds
			if target.has_method("apply_slow"):
				target.apply_slow(0.4, 1.5)
