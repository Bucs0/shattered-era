## BossLapuLapu.gd
## Boss: Lapu-Lapu — Chieftain of Mactan Island.
## Phase 1: spear combos. Phase 2: war cry buff + leap attack. Phase 3: frenzied strikes.
extends "res://scripts/enemies/BossBase.gd"

func _ready() -> void:
	boss_name           = "Lapu-Lapu"
	max_health          = 250
	phase2_threshold    = 0.55
	phase3_threshold    = 0.25
	move_speed_p1       = 130.0
	move_speed_p2       = 165.0
	move_speed_p3       = 200.0
	light_damage        = 18
	heavy_damage        = 34
	special_damage      = 50
	super._ready()

# ─── Phase Transitions ───────────────────────────────────────────────────────

func _enter_phase(phase: int) -> void:
	super._enter_phase(phase)
	match phase:
		2:
			# War cry — brief invincibility + speed boost
			_war_cry()
		3:
			# Frenzy — attack cooldown reduced
			$AttackTimer.wait_time = 0.5

func _war_cry() -> void:
	anim.play("war_cry")
	# Temporary invincibility
	var orig_method := self.take_damage
	set_physics_process(false)
	await get_tree().create_timer(1.2).timeout
	set_physics_process(true)

# ─── Special Attack: Leap Slam ────────────────────────────────────────────────

func _do_special() -> void:
	state = BossState.SPECIAL
	anim.play("leap_attack")
	$AttackTimer.start(1.8)

	# Jump toward player
	if target:
		var dir := sign(target.global_position.x - global_position.x)
		velocity.x = dir * 500.0
		velocity.y = -400.0

	await get_tree().create_timer(0.5).timeout

	# Land slam
	if target and is_instance_valid(target):
		var dist := global_position.distance_to(target.global_position)
		if dist < 140 and target.has_method("take_damage"):
			target.take_damage(special_damage)
			# Knockback
			if target.has_method("apply_knockback"):
				var kb_dir := sign(target.global_position.x - global_position.x)
				target.apply_knockback(Vector2(kb_dir * 350, -200))

	await get_tree().create_timer(0.4).timeout
	state = BossState.IDLE
