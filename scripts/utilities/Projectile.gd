## Projectile.gd
## Generic projectile — used for bullets, arrows, and energy blasts.
## Attach to any Area2D projectile scene. Call launch(direction, damage) to fire.
extends Area2D

@export var speed: float = 600.0
@export var lifetime: float = 2.0
@export var damage: int = 15
@export var piercing: bool = false   # If true, passes through targets without despawning

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var life_timer: Timer = $LifeTimer

var direction: Vector2 = Vector2.RIGHT
var launched: bool = false
var owner_group: String = ""   # "p1", "p2", or "enemy" — won't hit own group

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	life_timer.timeout.connect(queue_free)
	life_timer.start(lifetime)

func launch(dir: Vector2, dmg: int, spd: float = speed) -> void:
	direction = dir.normalized()
	damage = dmg
	speed = spd
	launched = true
	# Rotate sprite to face direction
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	if launched:
		global_position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	if body.is_in_group(owner_group):
		return
	if body.has_method("take_damage"):
		body.take_damage(damage)
	if not piercing:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	# Hit hurtboxes
	if area.is_in_group("hurtbox") and area.get_parent() != null:
		var parent: Node = area.get_parent()
		if parent.is_in_group(owner_group):
			return
		if parent.has_method("take_damage"):
			parent.take_damage(damage)
		if not piercing:
			queue_free()
