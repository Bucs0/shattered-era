## Player.gd
## Story Mode player controller for Mitchell Cassidy.
## Handles movement, jump (with coyote time), light/heavy attacks, hurt, death.
extends CharacterBody2D

# ─── Signals ─────────────────────────────────────────────────────────────────
signal health_changed(new_hp: int, max_hp: int)
signal player_died
signal attack_landed(damage: int, target: Node)

# ─── Stats ───────────────────────────────────────────────────────────────────
@export var max_health: int = 150
@export var move_speed: float = 250.0
@export var jump_force: float = -550.0
@export var light_attack_damage: int = 15
@export var heavy_attack_damage: int = 30
@export var player_index: int = 1

# ─── Node refs ───────────────────────────────────────────────────────────────
@onready var anim:              AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox:           Area2D           = $Hurtbox
@onready var attack_area_light: Area2D           = $AttackAreaLight
@onready var attack_area_heavy: Area2D           = $AttackAreaHeavy
@onready var coyote_timer:      Timer            = $CoyoteTimer
@onready var attack_cooldown:   Timer            = $AttackCooldown
@onready var hurt_timer:        Timer            = $HurtTimer

# ─── Runtime state ───────────────────────────────────────────────────────────
var current_health: int
var is_attacking: bool = false
var is_hurt: bool = false
var is_dead: bool = false
var facing_right: bool = true
var coyote_available: bool = false

const GRAVITY: float = 1200.0

var input_left: String
var input_right: String
var input_jump: String
var input_attack_light: String
var input_attack_heavy: String

# ─── Ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	current_health = max_health
	add_to_group("player")
	_setup_input_map()
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	hurt_timer.timeout.connect(func(): is_hurt = false)

func _setup_input_map() -> void:
	var p := "p%d_" % player_index
	input_left         = p + "left"
	input_right        = p + "right"
	input_jump         = p + "jump"
	input_attack_light = p + "attack_light"
	input_attack_heavy = p + "attack_heavy"

# ─── Physics ─────────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	_handle_movement()
	_handle_jump()
	if not is_attacking and not is_hurt:
		_handle_attack()
	_update_animation()
	move_and_slide()
	if is_on_floor():
		coyote_available = true

func _handle_movement() -> void:
	if is_attacking or is_hurt:
		velocity.x = move_toward(velocity.x, 0, move_speed * 2)
		return
	var dir: float = 0.0
	if Input.is_action_pressed(input_right): dir = 1.0
	elif Input.is_action_pressed(input_left): dir = -1.0
	velocity.x = dir * move_speed
	if dir != 0.0:
		facing_right = dir > 0
		anim.flip_h = not facing_right

func _handle_jump() -> void:
	if Input.is_action_just_pressed(input_jump) and (is_on_floor() or coyote_available):
		velocity.y = jump_force
		coyote_available = false

func _handle_attack() -> void:
	if attack_cooldown.time_left > 0:
		return
	if Input.is_action_just_pressed(input_attack_light):
		_do_attack("light")
	elif Input.is_action_just_pressed(input_attack_heavy):
		_do_attack("heavy")

func _do_attack(type: String) -> void:
	is_attacking = true
	var dmg: int
	var area: Area2D
	if type == "light":
		dmg  = light_attack_damage
		area = attack_area_light
		anim.play("attack_light")
		attack_cooldown.start(0.35)
	else:
		dmg  = heavy_attack_damage
		area = attack_area_heavy
		anim.play("attack_heavy")
		attack_cooldown.start(0.6)

	await get_tree().create_timer(0.1).timeout
	for body in area.get_overlapping_bodies():
		if body != self and body.has_method("take_damage"):
			body.take_damage(dmg)
			attack_landed.emit(dmg, body)

	await get_tree().create_timer(0.2).timeout
	is_attacking = false

# ─── Damage / Death ──────────────────────────────────────────────────────────
func take_damage(amount: int) -> void:
	if is_dead or is_hurt:
		return
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0:
		_die()
		return
	is_hurt = true
	anim.play("hurt")
	velocity.x = (-1.0 if facing_right else 1.0) * 200.0
	velocity.y = -150.0
	hurt_timer.start(0.4)

func _die() -> void:
	is_dead = true
	anim.play("death")
	player_died.emit()
	set_physics_process(false)

func heal(amount: int) -> void:
	current_health = min(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

# ─── Knockback (called by bosses/enemies) ────────────────────────────────────
func apply_knockback(force: Vector2) -> void:
	velocity += force

func apply_slow(factor: float, duration: float) -> void:
	var original := move_speed
	move_speed = original * factor
	await get_tree().create_timer(duration).timeout
	move_speed = original

# ─── Animation ───────────────────────────────────────────────────────────────
func _update_animation() -> void:
	if is_attacking or is_hurt or is_dead:
		return
	if not is_on_floor():
		anim.play("jump" if velocity.y < 0 else "fall")
	elif abs(velocity.x) > 10:
		anim.play("run")
	else:
		anim.play("idle")

# ─── Hurtbox ─────────────────────────────────────────────────────────────────
func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.has_meta("damage"):
		take_damage(area.get_meta("damage"))
