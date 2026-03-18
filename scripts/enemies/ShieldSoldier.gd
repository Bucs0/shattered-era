## ShieldSoldier.gd
## Mactan Island shield warrior — slower, higher HP, blocks frontal attacks.
extends "res://scripts/enemies/EnemyBase.gd"

var is_blocking: bool = false
var block_timer: float = 0.0

func _ready() -> void:
	max_health     = 60
	move_speed     = 65.0
	attack_damage  = 14
	attack_range   = 55.0
	detection_range = 220.0
	attack_cooldown_time = 1.4
	super._ready()

func _physics_process(delta: float) -> void:
	# Randomly raise shield when not attacking
	if state == State.CHASE and block_timer <= 0:
		is_blocking = randf() < 0.3
		block_timer = randf_range(0.8, 2.0)
	block_timer -= delta
	super._physics_process(delta)

func take_damage(amount: int) -> void:
	# Reduce frontal damage by 60% when blocking
	if is_blocking:
		amount = int(amount * 0.4)
	super.take_damage(amount)
