## BossBase.gd
## Base class for all Story Mode bosses. Extend per boss for unique specials.
extends CharacterBody2D

signal boss_defeated(boss_name: String)
signal health_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)

@export var boss_name: String = "Boss"
@export var max_health: int = 300
@export var phase2_threshold: float = 0.5
@export var phase3_threshold: float = 0.25
@export var move_speed_p1: float = 140.0
@export var move_speed_p2: float = 180.0
@export var move_speed_p3: float = 220.0
@export var light_damage: int = 20
@export var heavy_damage: int = 38
@export var special_damage: int = 55

@onready var anim:         AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_timer: Timer            = $AttackTimer
@onready var phase_timer:  Timer            = $PhaseTimer
@onready var hurt_timer:   Timer            = $HurtTimer
@onready var special_area: Area2D           = $SpecialArea

enum BossState { INTRO, IDLE, CHASE, LIGHT_ATTACK, HEAVY_ATTACK, SPECIAL, HURT, STAGGER, DEAD }
var state: BossState = BossState.INTRO

var current_health: int
var current_phase: int = 1
var move_speed: float
var target: Node2D = null
var is_hurt: bool = false
const GRAVITY: float = 1200.0

func _ready() -> void:
	current_health = max_health
	move_speed = move_speed_p1
	hurt_timer.timeout.connect(func(): is_hurt = false; state = BossState.CHASE)
	add_to_group("enemy")
	_play_intro()

func _play_intro() -> void:
	# Only play intro animation if it exists
	if anim.sprite_frames and anim.sprite_frames.has_animation("intro"):
		anim.play("intro")
		await anim.animation_finished
	else:
		await get_tree().process_frame
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		target = players[0]
	state = BossState.IDLE

func _physics_process(delta: float) -> void:
	if state == BossState.DEAD or state == BossState.INTRO:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	_run_state_machine(delta)
	_face_target()
	move_and_slide()

func _run_state_machine(delta: float) -> void:
	match state:
		BossState.IDLE:
			velocity.x = 0
			_safe_play("idle")
			if target and attack_timer.is_stopped():
				state = BossState.CHASE
		BossState.CHASE:
			_chase_target()
		BossState.LIGHT_ATTACK, BossState.HEAVY_ATTACK, BossState.SPECIAL:
			velocity.x = 0
		BossState.HURT:
			velocity.x = move_toward(velocity.x, 0, 400 * delta)
		BossState.STAGGER:
			velocity.x = 0
			_safe_play("stagger")

func _chase_target() -> void:
	if not target or not is_instance_valid(target):
		state = BossState.IDLE
		return
	var dist := global_position.distance_to(target.global_position)
	var dir  := sign(target.global_position.x - global_position.x)
	if dist < 90:
		_decide_attack()
		return
	velocity.x = dir * move_speed
	_safe_play("walk")

func _decide_attack() -> void:
	if not attack_timer.is_stopped():
		return
	var roll := randf()
	if current_phase == 3 and roll < 0.3:
		_do_special()
	elif roll < 0.55:
		_do_light()
	else:
		_do_heavy()

func _do_light() -> void:
	state = BossState.LIGHT_ATTACK
	_safe_play("attack_light")
	attack_timer.start(0.8)
	_hit_target_delayed(light_damage)

func _do_heavy() -> void:
	state = BossState.HEAVY_ATTACK
	_safe_play("attack_heavy")
	attack_timer.start(1.2)
	_hit_target_delayed(heavy_damage)

func _do_special() -> void:
	state = BossState.SPECIAL
	_safe_play("special")
	attack_timer.start(2.0)
	await get_tree().create_timer(0.3).timeout
	_hit_target_delayed(special_damage)

func _hit_target_delayed(dmg: int) -> void:
	await get_tree().create_timer(0.15).timeout
	if target and is_instance_valid(target):
		var dist := global_position.distance_to(target.global_position)
		if dist < 130 and target.has_method("take_damage"):
			target.take_damage(dmg)
	state = BossState.IDLE

func _face_target() -> void:
	if target and is_instance_valid(target):
		anim.flip_h = not (target.global_position.x > global_position.x)

func take_damage(amount: int) -> void:
	if state == BossState.DEAD:
		return
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	_check_phase()
	if current_health <= 0:
		_die()
		return
	is_hurt = true
	state = BossState.HURT
	_safe_play("hurt")
	velocity.y = -80.0
	hurt_timer.start(0.25)

func apply_knockback(force: Vector2) -> void:
	velocity += force

func _check_phase() -> void:
	var ratio := float(current_health) / float(max_health)
	var new_phase := current_phase
	if ratio <= phase3_threshold:
		new_phase = 3
	elif ratio <= phase2_threshold:
		new_phase = 2
	if new_phase != current_phase:
		current_phase = new_phase
		_enter_phase(current_phase)

func _enter_phase(phase: int) -> void:
	phase_changed.emit(phase)
	match phase:
		2: move_speed = move_speed_p2; _safe_play("phase_transition")
		3: move_speed = move_speed_p3; _safe_play("phase_transition")

func _die() -> void:
	state = BossState.DEAD
	_safe_play("death")
	set_physics_process(false)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	await get_tree().create_timer(1.2).timeout
	boss_defeated.emit(boss_name)

# ─── Safe animation helper — won't crash if animation doesn't exist yet ───────
func _safe_play(anim_name: String) -> void:
	if anim.sprite_frames and anim.sprite_frames.has_animation(anim_name):
		anim.play(anim_name)
