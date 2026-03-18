## EnemyBase.gd
## Base AI enemy — state machine: IDLE → PATROL → CHASE → ATTACK → HURT → DEAD
extends CharacterBody2D

signal enemy_died(enemy: Node)

@export var max_health: int = 40
@export var move_speed: float = 80.0
@export var attack_damage: int = 10
@export var attack_range: float = 60.0
@export var detection_range: float = 250.0
@export var attack_cooldown_time: float = 1.2

@onready var anim:            AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_zone:  Area2D           = $DetectionZone
@onready var attack_zone:     Area2D           = $AttackZone
@onready var attack_timer:    Timer            = $AttackTimer
@onready var hurt_timer:      Timer            = $HurtTimer

enum State { IDLE, PATROL, CHASE, ATTACK, HURT, DEAD }
var state: State = State.IDLE

var current_health: int
var target: Node2D = null
var patrol_direction: float = 1.0
var patrol_timer: float = 0.0
const GRAVITY: float = 1200.0

func _ready() -> void:
	current_health = max_health
	add_to_group("enemy")
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	hurt_timer.timeout.connect(func(): if state != State.DEAD: state = State.CHASE)
	detection_zone.body_entered.connect(_on_body_entered_detection)
	detection_zone.body_exited.connect(_on_body_exited_detection)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	match state:
		State.IDLE:    _do_idle(delta)
		State.PATROL:  _do_patrol(delta)
		State.CHASE:   _do_chase()
		State.ATTACK:  velocity.x = 0
		State.HURT:    velocity.x = move_toward(velocity.x, 0, 300 * delta)
	move_and_slide()

func _do_idle(delta: float) -> void:
	velocity.x = 0
	_safe_play("idle")
	patrol_timer -= delta
	if patrol_timer <= 0:
		state = State.PATROL
		patrol_timer = randf_range(1.5, 3.0)

func _do_patrol(delta: float) -> void:
	velocity.x = patrol_direction * (move_speed * 0.5)
	_safe_play("walk")
	anim.flip_h = patrol_direction < 0
	patrol_timer -= delta
	if patrol_timer <= 0:
		patrol_direction *= -1.0
		state = State.IDLE
		patrol_timer = randf_range(1.0, 2.5)
	if not is_on_floor():
		patrol_direction *= -1.0

func _do_chase() -> void:
	if target == null or not is_instance_valid(target):
		state = State.IDLE
		return
	var dist := global_position.distance_to(target.global_position)
	if dist > detection_range * 1.5:
		state = State.IDLE
		target = null
		return
	if dist <= attack_range:
		if attack_timer.is_stopped():
			state = State.ATTACK
			_do_attack()
		return
	var dir := sign(target.global_position.x - global_position.x)
	velocity.x = dir * move_speed
	_safe_play("walk")
	anim.flip_h = dir < 0

func _do_attack() -> void:
	_safe_play("attack")
	attack_timer.start(attack_cooldown_time)
	await get_tree().create_timer(0.2).timeout
	if target and is_instance_valid(target):
		if global_position.distance_to(target.global_position) <= attack_range:
			if target.has_method("take_damage"):
				target.take_damage(attack_damage)

func _on_attack_timer_timeout() -> void:
	if state != State.DEAD:
		state = State.CHASE

func _on_body_entered_detection(body: Node2D) -> void:
	if body.is_in_group("player") and state not in [State.HURT, State.DEAD]:
		target = body
		state = State.CHASE

func _on_body_exited_detection(body: Node2D) -> void:
	if body == target:
		target = null
		state = State.PATROL

func take_damage(amount: int) -> void:
	if state == State.DEAD:
		return
	current_health -= amount
	if current_health <= 0:
		_die()
		return
	state = State.HURT
	_safe_play("hurt")
	velocity.y = -100.0
	hurt_timer.start(0.3)

func _die() -> void:
	state = State.DEAD
	current_health = 0
	_safe_play("death")
	set_physics_process(false)
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	enemy_died.emit(self)
	await get_tree().create_timer(1.0).timeout
	queue_free()

func _safe_play(anim_name: String) -> void:
	if anim.sprite_frames and anim.sprite_frames.has_animation(anim_name):
		anim.play(anim_name)
