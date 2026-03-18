## BossMusashi.gd
## Boss: Musashi Miyamoto — Sword Saint of Japan.
## Phase 1: single katana. Phase 2: dual swords. Phase 3: parry stance + iaido dash.
extends "res://scripts/enemies/BossBase.gd"

var parry_stance: bool = false
var parry_window: float = 0.0

func _ready() -> void:
	boss_name           = "Musashi Miyamoto"
	max_health          = 300
	phase2_threshold    = 0.5
	phase3_threshold    = 0.3
	move_speed_p1       = 150.0
	move_speed_p2       = 185.0
	move_speed_p3       = 230.0
	light_damage        = 22
	heavy_damage        = 40
	special_damage      = 60
	super._ready()

func _physics_process(delta: float) -> void:
	# Parry window
	if parry_window > 0:
		parry_window -= delta
		if parry_window <= 0:
			parry_stance = false
	super._physics_process(delta)

func _enter_phase(phase: int) -> void:
	super._enter_phase(phase)
	match phase:
		2:
			anim.play("draw_second_sword")
			# Dual swords: light attack now hits twice
			light_damage = int(light_damage * 1.3)
		3:
			# Parry stance becomes more frequent
			pass

# ─── Special: Iaido Dash Cut ─────────────────────────────────────────────────

func _do_special() -> void:
	state = BossState.SPECIAL
	parry_stance = true
	parry_window = 0.6
	anim.play("iaido_stance")
	$AttackTimer.start(2.2)

	await get_tree().create_timer(0.6).timeout
	parry_stance = false

	# Dash across the screen cutting everything in range
	if target and is_instance_valid(target):
		var dir := sign(target.global_position.x - global_position.x)
		velocity.x = dir * 900.0
		anim.play("iaido_cut")
		await get_tree().create_timer(0.15).timeout
		# Hit anything in a wide arc
		for body in $SpecialArea.get_overlapping_bodies():
			if body != self and body.has_method("take_damage"):
				body.take_damage(special_damage)
		velocity.x = 0

	await get_tree().create_timer(0.4).timeout
	state = BossState.IDLE

# ─── Parry: Reflect damage when in stance ────────────────────────────────────

func take_damage(amount: int) -> void:
	if parry_stance:
		parry_stance = false
		parry_window = 0.0
		anim.play("parry")
		# Reflect 50% damage back to attacker
		if target and is_instance_valid(target) and target.has_method("take_damage"):
			target.take_damage(int(amount * 0.5))
		return
	super.take_damage(amount)
