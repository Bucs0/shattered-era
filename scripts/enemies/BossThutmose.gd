## BossThutmose.gd
## Boss: Thutmose III — Napoleon of Ancient Egypt.
## Phase 1: khepesh sword. Phase 2: arrow volley. Phase 3: divine wrath beam.
extends "res://scripts/enemies/BossBase.gd"

@export var arrow_scene: PackedScene

func _ready() -> void:
	boss_name           = "Thutmose III"
	max_health          = 340
	phase2_threshold    = 0.5
	phase3_threshold    = 0.25
	move_speed_p1       = 130.0
	move_speed_p2       = 155.0
	move_speed_p3       = 180.0
	light_damage        = 22
	heavy_damage        = 40
	special_damage      = 65
	super._ready()

func _enter_phase(phase: int) -> void:
	super._enter_phase(phase)
	match phase:
		2:
			anim.play("raise_bow")
		3:
			anim.play("divine_aura")

# ─── Special: Arrow Volley (Phase 2) / Divine Wrath (Phase 3) ────────────────

func _do_special() -> void:
	state = BossState.SPECIAL
	$AttackTimer.start(2.0)

	if current_phase >= 3:
		await _divine_wrath()
	else:
		await _arrow_volley()

	state = BossState.IDLE

func _arrow_volley() -> void:
	anim.play("arrow_volley")
	# Fire 5 arrows in an arc
	for i in range(5):
		await get_tree().create_timer(0.1).timeout
		if arrow_scene and target and is_instance_valid(target):
			var arrow: Node = arrow_scene.instantiate()
			get_parent().add_child(arrow)
			arrow.global_position = global_position + Vector2(0, -30)
			var dir: Vector2 = (target.global_position - global_position).normalized()
			var angle: float = deg_to_rad((i - 2) * 10.0)
			if arrow.has_method("launch"):
				arrow.launch(dir.rotated(angle), 15)
		else:
			# Fallback direct hit
			if target and is_instance_valid(target):
				var dist := global_position.distance_to(target.global_position)
				if dist < 350 and target.has_method("take_damage"):
					target.take_damage(int(special_damage * 0.2))
	await get_tree().create_timer(0.5).timeout

func _divine_wrath() -> void:
	anim.play("divine_wrath")
	# Ground slam — AoE centered on Thutmose
	await get_tree().create_timer(0.8).timeout
	for body in $SpecialArea.get_overlapping_bodies():
		if body != self and body.has_method("take_damage"):
			body.take_damage(special_damage)
	# Screen shake signal
	if get_tree().root.has_node("Camera2D"):
		pass  # Camera shake can be wired later
	await get_tree().create_timer(0.4).timeout
