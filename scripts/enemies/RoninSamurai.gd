## RoninSamurai.gd
## Sekigahara ronin — fast, high damage, parry mechanic.
extends "res://scripts/enemies/EnemyBase.gd"

var parry_active: bool = false
var parry_timer: float = 0.0

func _ready() -> void:
	max_health     = 50
	move_speed     = 105.0
	attack_damage  = 16
	attack_range   = 60.0
	detection_range = 280.0
	attack_cooldown_time = 1.1
	super._ready()

func _physics_process(delta: float) -> void:
	# Parry window: briefly invincible before counter-attack
	if state == State.CHASE and parry_timer <= 0 and randf() < 0.015:
		parry_active = true
		parry_timer = 0.5
		anim.play("parry")
	if parry_timer > 0:
		parry_timer -= delta
		if parry_timer <= 0:
			parry_active = false
	super._physics_process(delta)

func take_damage(amount: int) -> void:
	if parry_active:
		# Parry deflects the hit and instantly counter-attacks
		parry_active = false
		if target and is_instance_valid(target) and target.has_method("take_damage"):
			target.take_damage(attack_damage)
		return
	super.take_damage(amount)
