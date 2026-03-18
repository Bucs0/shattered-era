## EgyptianSoldier.gd
## Pyramid of Giza soldier — staff attacks, high aggression, summons in pairs.
extends "res://scripts/enemies/EnemyBase.gd"

func _ready() -> void:
	max_health     = 55
	move_speed     = 80.0
	attack_damage  = 13
	attack_range   = 68.0
	detection_range = 260.0
	attack_cooldown_time = 1.1
	super._ready()
