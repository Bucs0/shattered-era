## BossVictor.gd
## Boss: Victor Mortis — Mad Scientist with Fission Orb powers.
## Final boss of Story Mode. Uses energy blasts, teleport, and orbital shards.
extends "res://scripts/enemies/BossBase.gd"

@export var energy_blast_scene: PackedScene
@export var orbital_shard_scene: PackedScene

var orb_shield_active: bool = false
var orb_shield_timer: float = 0.0

func _ready() -> void:
	boss_name           = "Victor Mortis"
	max_health          = 400
	phase2_threshold    = 0.6
	phase3_threshold    = 0.3
	move_speed_p1       = 110.0
	move_speed_p2       = 140.0
	move_speed_p3       = 160.0
	light_damage        = 18
	heavy_damage        = 35
	special_damage      = 70
	super._ready()

func _physics_process(delta: float) -> void:
	# Orb shield dissipates over time
	if orb_shield_active:
		orb_shield_timer -= delta
		if orb_shield_timer <= 0:
			orb_shield_active = false
			anim.set_frame_and_progress(0, 0)
	super._physics_process(delta)

func _enter_phase(phase: int) -> void:
	super._enter_phase(phase)
	match phase:
		2:
			# Activate orb shield briefly on phase transition
			orb_shield_active = true
			orb_shield_timer = 2.0
			anim.play("orb_shield")
		3:
			# Spawn 3 orbital shards that orbit Victor
			_spawn_orbital_shards()

func _spawn_orbital_shards() -> void:
	if orbital_shard_scene == null:
		return
	for i in range(3):
		var shard: Node = orbital_shard_scene.instantiate()
		add_child(shard)    # Parent to Victor so they orbit him
		var angle: float = deg_to_rad(i * 120.0)
		if shard.has_method("set_orbit"):
			shard.set_orbit(angle, 80.0, 8, 15)   # angle, radius, damage, speed_deg

# ─── Take Damage — Orb Shield Absorbs One Hit ────────────────────────────────

func take_damage(amount: int) -> void:
	if orb_shield_active:
		orb_shield_active = false
		orb_shield_timer = 0.0
		# Shield absorbs the hit, flashes
		anim.play("shield_break")
		return
	super.take_damage(amount)

# ─── Special: Energy Blast / Teleport ────────────────────────────────────────

func _do_special() -> void:
	state = BossState.SPECIAL
	$AttackTimer.start(2.2)

	if current_phase >= 3:
		await _fission_overload()
	elif current_phase == 2:
		await _teleport_strike()
	else:
		await _energy_blast()

	state = BossState.IDLE

func _energy_blast() -> void:
	anim.play("energy_blast")
	await get_tree().create_timer(0.3).timeout
	if energy_blast_scene and target and is_instance_valid(target):
		var blast: Node = energy_blast_scene.instantiate()
		get_parent().add_child(blast)
		blast.global_position = global_position + Vector2(50 if not anim.flip_h else -50, -10)
		var dir: Vector2 = (target.global_position - global_position).normalized()
		if blast.has_method("launch"):
			blast.launch(dir, special_damage)
	else:
		if target and is_instance_valid(target):
			var dist := global_position.distance_to(target.global_position)
			if dist < 350 and target.has_method("take_damage"):
				target.take_damage(int(special_damage * 0.8))
	await get_tree().create_timer(0.5).timeout

func _teleport_strike() -> void:
	# Teleport behind player, then strike
	anim.play("teleport_out")
	await get_tree().create_timer(0.3).timeout
	if target and is_instance_valid(target):
		var behind: float = target.global_position.x + (80.0 if anim.flip_h else -80.0)
		global_position = Vector2(behind, target.global_position.y)
	anim.play("teleport_in")
	await get_tree().create_timer(0.2).timeout
	if target and is_instance_valid(target):
		var dist := global_position.distance_to(target.global_position)
		if dist < 100 and target.has_method("take_damage"):
			target.take_damage(special_damage)

func _fission_overload() -> void:
	# Screen-filling burst — telegraphed with 1 second warning
	anim.play("fission_charge")
	await get_tree().create_timer(1.0).timeout
	anim.play("fission_overload")
	# Hit all players in scene
	for body in get_tree().get_nodes_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(special_damage)
	await get_tree().create_timer(0.6).timeout
