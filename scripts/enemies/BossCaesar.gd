## BossCaesar.gd
## Boss: Julius Caesar — Dictator of Rome.
## Phase 1: sword + shield. Phase 2: calls reinforcement legionnaires. Phase 3: formation charge.
extends "res://scripts/enemies/BossBase.gd"

@export var legionnaire_reinforcement_scene: PackedScene
var reinforcements_called: bool = false

func _ready() -> void:
	boss_name           = "Julius Caesar"
	max_health          = 320
	phase2_threshold    = 0.55
	phase3_threshold    = 0.3
	move_speed_p1       = 125.0
	move_speed_p2       = 150.0
	move_speed_p3       = 170.0
	light_damage        = 20
	heavy_damage        = 38
	special_damage      = 52
	super._ready()

func _enter_phase(phase: int) -> void:
	super._enter_phase(phase)
	match phase:
		2:
			if not reinforcements_called:
				reinforcements_called = true
				_call_reinforcements()
		3:
			anim.play("formation_ready")

func _call_reinforcements() -> void:
	anim.play("battle_cry")
	await get_tree().create_timer(1.0).timeout
	# Spawn 2 legionnaires
	if legionnaire_reinforcement_scene == null:
		return
	for i in range(2):
		var soldier: Node = legionnaire_reinforcement_scene.instantiate()
		get_parent().add_child(soldier)
		var offset: float = 150.0 * (1 if i == 0 else -1)
		soldier.global_position = global_position + Vector2(offset, 0)

# ─── Special: Testudo Formation Charge ───────────────────────────────────────

func _do_special() -> void:
	state = BossState.SPECIAL
	anim.play("testudo_charge")
	$AttackTimer.start(2.5)

	# Caesar charges across the screen in a shield formation
	if target and is_instance_valid(target):
		var dir := sign(target.global_position.x - global_position.x)
		velocity.x = dir * 600.0
		# Temporarily reduce incoming damage during charge
		var orig_speed := move_speed
		move_speed = 0.0    # Lock movement AI during manual charge

		await get_tree().create_timer(0.4).timeout

		# Hit all enemies in path
		for body in $SpecialArea.get_overlapping_bodies():
			if body != self and body.has_method("take_damage"):
				body.take_damage(special_damage)

		velocity.x = 0
		move_speed = orig_speed

	await get_tree().create_timer(0.3).timeout
	state = BossState.IDLE
