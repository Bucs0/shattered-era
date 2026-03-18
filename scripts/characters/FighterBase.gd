## FighterBase.gd
## Smash Bros style fighter: damage %, knockback scaling, stocks, double jump.
## Extend per character to override specials.
extends CharacterBody2D

# ─── Signals ──────────────────────────────────────────────────────────────────
signal damage_changed(new_pct: float)     # % increases as you get hit
signal stock_lost(stocks_remaining: int)
signal fighter_eliminated
signal fighter_died(fighter: Node)        # kept for compat

# ─── Exported stats ───────────────────────────────────────────────────────────
@export var character_name: String = "Fighter"
@export var max_stocks: int = 3
@export var move_speed: float = 220.0
@export var jump_force: float = -680.0
@export var double_jump_force: float = -600.0
@export var fall_speed: float = 1400.0       # gravity
@export var fast_fall_speed: float = 2400.0  # when pressing down in air
@export var light_damage: float = 6.0        # damage %
@export var heavy_damage: float = 12.0
@export var special_damage: float = 18.0
@export var light_kb: float = 280.0          # base knockback force
@export var heavy_kb: float = 480.0
@export var special_kb: float = 600.0
@export var player_index: int = 1
@export var team: int = 0                    # 0 = red, 1 = blue (2v2)

# ─── Node refs ────────────────────────────────────────────────────────────────
@onready var anim:              Node2D = $AnimatedSprite2D
@onready var attack_light_area: Area2D = $AttackLightArea
@onready var attack_heavy_area: Area2D = $AttackHeavyArea
@onready var special_area:      Area2D = $SpecialArea
@onready var hurtbox:           Area2D = $Hurtbox
@onready var attack_cooldown:   Timer  = $AttackCooldown
@onready var hurt_timer:        Timer  = $HurtTimer
@onready var special_cooldown:  Timer  = $SpecialCooldown

# ─── Runtime state ────────────────────────────────────────────────────────────
var stocks: int
var damage_pct: float = 0.0     # Smash-style damage percent (0–999%)
var is_attacking: bool = false
var is_hurt: bool = false
var is_dead: bool = false
var is_eliminated: bool = false
var facing_right: bool = true
var special_meter: float = 0.0
var has_double_jump: bool = true
var is_fast_falling: bool = false
var respawn_timer: float = 0.0
var is_respawning: bool = false

# Team color tint applied to placeholder
const TEAM_COLORS := [Color(1, 0.35, 0.35), Color(0.35, 0.55, 1.0),
					  Color(0.35, 1.0, 0.45), Color(1.0, 0.8, 0.2)]

const SPECIAL_THRESHOLD: float = 100.0
const GRAVITY: float = 1400.0
const BLAST_ZONE_LEFT:   float = -300.0
const BLAST_ZONE_RIGHT:  float = 1580.0
const BLAST_ZONE_TOP:    float = -400.0
const BLAST_ZONE_BOTTOM: float = 900.0
const RESPAWN_TIME:      float = 2.0
var spawn_position: Vector2 = Vector2(640, 500)

var input_left: String
var input_right: String
var input_jump: String
var input_down: String
var input_light: String
var input_heavy: String
var input_special: String
var input_shield: String

# ─── Ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	stocks = max_stocks
	_assign_inputs()
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	hurt_timer.timeout.connect(func(): is_hurt = false)
	# Apply team color to placeholder
	if anim and anim.has_method("play") == false:
		pass  # real sprite, no tint needed
	modulate = TEAM_COLORS[team % TEAM_COLORS.size()].lerp(Color.WHITE, 0.4)

func _assign_inputs() -> void:
	var p := "p%d_" % player_index
	input_left   = p + "left"
	input_right  = p + "right"
	input_jump   = p + "jump"
	input_down   = p + "down"
	input_light  = p + "attack_light"
	input_heavy  = p + "attack_heavy"
	input_special = p + "special"
	input_shield  = p + "block"

# ─── Physics ──────────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if is_eliminated:
		return

	if is_respawning:
		respawn_timer -= delta
		if respawn_timer <= 0:
			_finish_respawn()
		return

	# Gravity — fast fall when pressing down in air
	if not is_on_floor():
		if Input.is_action_pressed(input_down) and velocity.y > 0:
			velocity.y += fast_fall_speed * delta
			is_fast_falling = true
		else:
			velocity.y += GRAVITY * delta
			is_fast_falling = false
	else:
		has_double_jump = true
		is_fast_falling = false

	_handle_movement()
	if not is_attacking and not is_hurt:
		_handle_jump()
		_handle_actions()

	_face_opponents()
	_animate()
	move_and_slide()

	# Check blast zones
	_check_blast_zone()

func _handle_movement() -> void:
	if is_hurt:
		# Reduce horizontal velocity during hit stun (air drift)
		velocity.x = move_toward(velocity.x, 0, move_speed * 0.8)
		return
	var dir: float = 0.0
	if Input.is_action_pressed(input_right): dir = 1.0
	elif Input.is_action_pressed(input_left): dir = -1.0

	if is_on_floor():
		velocity.x = dir * move_speed
	else:
		# Air mobility (slightly reduced)
		velocity.x = move_toward(velocity.x, dir * move_speed, move_speed * 2.5)

func _handle_jump() -> void:
	if Input.is_action_just_pressed(input_jump):
		if is_on_floor():
			velocity.y = jump_force
			_anim_play("jump")
		elif has_double_jump:
			has_double_jump = false
			velocity.y = double_jump_force
			_anim_play("double_jump")

func _handle_actions() -> void:
	if attack_cooldown.time_left > 0:
		return
	if Input.is_action_just_pressed(input_special) and special_meter >= SPECIAL_THRESHOLD:
		_do_special()
	elif Input.is_action_just_pressed(input_heavy):
		_do_attack("heavy")
	elif Input.is_action_just_pressed(input_light):
		_do_attack("light")

# ─── Attacks ──────────────────────────────────────────────────────────────────
func _do_attack(type: String) -> void:
	is_attacking = true
	var dmg: float
	var kb: float
	var area: Area2D
	if type == "light":
		dmg  = light_damage
		kb   = light_kb
		area = attack_light_area
		_anim_play("attack_light")
		attack_cooldown.start(0.28)
	else:
		dmg  = heavy_damage
		kb   = heavy_kb
		area = attack_heavy_area
		_anim_play("attack_heavy")
		attack_cooldown.start(0.5)

	await get_tree().create_timer(0.1).timeout
	for body in area.get_overlapping_bodies():
		if _is_valid_target(body):
			var dir := sign(body.global_position.x - global_position.x)
			body.receive_hit(dmg, Vector2(dir, -0.6).normalized() * kb, self)
			_gain_special(10.0)

	await get_tree().create_timer(0.15).timeout
	is_attacking = false

func _do_special() -> void:
	special_meter = 0.0
	is_attacking = true
	_anim_play("special")
	attack_cooldown.start(0.85)
	await get_tree().create_timer(0.18).timeout
	for body in special_area.get_overlapping_bodies():
		if _is_valid_target(body):
			var dir := sign(body.global_position.x - global_position.x)
			body.receive_hit(special_damage, Vector2(dir, -0.8).normalized() * special_kb, self)
	await get_tree().create_timer(0.25).timeout
	is_attacking = false

# ─── Receiving hits (Smash style) ─────────────────────────────────────────────
func receive_hit(dmg: float, knockback: Vector2, _attacker: Node = null) -> void:
	if is_eliminated or is_respawning:
		return
	# Shield absorbs hit
	if Input.is_action_pressed(input_shield):
		# Shielding — minimal hitstun, reduced knockback
		velocity += knockback * 0.15
		return

	damage_pct += dmg
	damage_changed.emit(damage_pct)
	_gain_special(6.0)

	# Knockback scales with damage %: higher % = launched further
	var scale := 1.0 + (damage_pct / 60.0)
	velocity = knockback * scale

	is_hurt = true
	_anim_play("hurt")
	hurt_timer.start(max(0.2, min(0.6, damage_pct / 120.0)))

# ─── Blast zone check ─────────────────────────────────────────────────────────
func _check_blast_zone() -> void:
	var pos := global_position
	if pos.x < BLAST_ZONE_LEFT or pos.x > BLAST_ZONE_RIGHT or \
	   pos.y < BLAST_ZONE_TOP  or pos.y > BLAST_ZONE_BOTTOM:
		_lose_stock()

func _lose_stock() -> void:
	stocks -= 1
	damage_pct = 0.0
	damage_changed.emit(0.0)
	stock_lost.emit(stocks)

	if stocks <= 0:
		_eliminate()
	else:
		_start_respawn()

func _start_respawn() -> void:
	is_respawning = true
	respawn_timer = RESPAWN_TIME
	visible = false
	velocity = Vector2.ZERO
	set_physics_process(false)

func _finish_respawn() -> void:
	is_respawning = false
	global_position = spawn_position
	visible = true
	velocity = Vector2.ZERO
	has_double_jump = true
	set_physics_process(true)
	_anim_play("idle")

func _eliminate() -> void:
	is_eliminated = true
	visible = false
	set_physics_process(false)
	fighter_died.emit(self)
	fighter_eliminated.emit()

# ─── Validation ───────────────────────────────────────────────────────────────
func _is_valid_target(body: Node) -> bool:
	if body == self or not body.has_method("receive_hit"):
		return false
	# FFA: hit anyone else
	if GameManager.current_mode == GameManager.GameMode.VS_FFA:
		return true
	# Teams: don't hit teammates
	if body.get("team") == team:
		return false
	return true

func _face_opponents() -> void:
	# Face nearest active opponent
	var nearest_dist := INF
	var nearest_x := global_position.x + 1.0
	for body in get_tree().get_nodes_in_group("fighter"):
		if body == self or not is_instance_valid(body):
			continue
		if body.get("is_eliminated"):
			continue
		var d := global_position.distance_to(body.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest_x = body.global_position.x
	facing_right = nearest_x >= global_position.x
	if anim and "flip_h" in anim:
		anim.flip_h = not facing_right

func _animate() -> void:
	if is_attacking or is_hurt or is_eliminated:
		return
	if not is_on_floor():
		_anim_play("jump" if velocity.y < 0 else "fall")
	elif abs(velocity.x) > 10:
		_anim_play("walk")
	else:
		_anim_play("idle")

# ─── Utilities ────────────────────────────────────────────────────────────────
func _gain_special(amount: float) -> void:
	special_meter = min(special_meter + amount, SPECIAL_THRESHOLD)

func _anim_play(anim_name: String) -> void:
	if anim == null: return
	if anim is AnimatedSprite2D:
		if anim.sprite_frames and anim.sprite_frames.has_animation(anim_name):
			anim.play(anim_name)
	elif anim.has_method("play"):
		anim.play(anim_name)

func apply_knockback(force: Vector2) -> void:
	velocity += force

func reset_for_round(spawn_pos: Vector2) -> void:
	spawn_position = spawn_pos
	stocks = max_stocks
	damage_pct = 0.0
	is_eliminated = false
	is_respawning = false
	is_attacking = false
	is_hurt = false
	special_meter = 0.0
	has_double_jump = true
	velocity = Vector2.ZERO
	global_position = spawn_pos
	visible = true
	set_physics_process(true)
	damage_changed.emit(0.0)
	_anim_play("idle")
