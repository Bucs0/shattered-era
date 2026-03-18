## Legionnaire.gd
## Roman legionnaire — high HP, shield + spear, slow but hard-hitting.
extends "res://scripts/enemies/EnemyBase.gd"

func _ready() -> void:
	max_health     = 70
	move_speed     = 70.0
	attack_damage  = 18
	attack_range   = 65.0
	detection_range = 230.0
	attack_cooldown_time = 1.5
	super._ready()

func take_damage(amount: int) -> void:
	# Legionnaires have thick armour: reduce all damage by 25%
	amount = int(amount * 0.75)
	super.take_damage(amount)
