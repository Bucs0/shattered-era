## BossBlackbeard.gd
## Boss: Blackbeard — Captain of the Flying Dutchman.
## Phase 1: cutlass slashes. Phase 2: pistol shots (projectiles). Phase 3: smoke screen + flurry.
extends "res://scripts/enemies/BossBase.gd"

@export var pistol_bullet_scene: PackedScene

func _ready() -> void:
	boss_name           = "Blackbeard"
	max_health          = 280
	phase2_threshold    = 0.5
	phase3_threshold    = 0.25
	move_speed_p1       = 120.0
	move_speed_p2       = 145.0
	move_speed_p3       = 175.0
	light_damage        = 20
	heavy_damage        = 36
	special_damage      = 55
	super._ready()

func _enter_phase(phase: int) -> void:
	super._enter_phase(phase)
	match phase:
		2:
			anim.play("draw_pistols")

# ─── Special: Pistol Volley (Phase 2+) ───────────────────────────────────────

func _do_special() -> void:
	if current_phase < 2:
		_do_heavy()
		return

	state = BossState.SPECIAL
	anim.play("pistol_shot")
	$AttackTimer.start(2.0)

	# Fire 3 bullets in spread if scene is available
	for i in range(3):
		await get_tree().create_timer(0.15).timeout
		_fire_bullet(i - 1)   # -1, 0, 1 angle offsets

	await get_tree().create_timer(0.4).timeout
	state = BossState.IDLE

func _fire_bullet(angle_offset: int) -> void:
	if pistol_bullet_scene == null or target == null:
		# Fallback: direct damage
		if target and is_instance_valid(target):
			var dist := global_position.distance_to(target.global_position)
			if dist < 300 and target.has_method("take_damage"):
				target.take_damage(int(special_damage * 0.35))
		return

	var bullet: Node = pistol_bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = global_position + Vector2(40 if anim.flip_h == false else -40, -20)

	var base_dir: Vector2 = (target.global_position - global_position).normalized()
	var spread_angle: float = deg_to_rad(angle_offset * 12.0)
	var dir: Vector2 = base_dir.rotated(spread_angle)
	if bullet.has_method("launch"):
		bullet.launch(dir, 20)

# ─── Phase 3: Smoke Screen ────────────────────────────────────────────────────

func _enter_smoke_phase() -> void:
	# Visual only — teleport behind player
	if target:
		var behind_x: float = target.global_position.x + (-80.0 if anim.flip_h else 80.0)
		global_position = Vector2(behind_x, target.global_position.y)
