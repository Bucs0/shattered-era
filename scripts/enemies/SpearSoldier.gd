## SpearSoldier.gd
## Mactan Island spear warrior — fast, low HP, no blocking.
## Attach to SpearSoldier.tscn (CharacterBody2D in group "enemy")
extends "res://scripts/enemies/EnemyBase.gd"

func _ready() -> void:
	max_health     = 35
	move_speed     = 95.0
	attack_damage  = 10
	attack_range   = 70.0
	detection_range = 240.0
	attack_cooldown_time = 1.0
	super._ready()
