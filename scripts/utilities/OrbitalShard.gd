## OrbitalShard.gd
## Orbits its parent (Victor Mortis) and damages anything it touches.
## Parent this node to the boss/fighter scene.
extends Area2D

var orbit_angle: float = 0.0
var orbit_radius: float = 80.0
var orbit_speed_deg: float = 120.0  # degrees per second
var shard_damage: int = 8

func _ready() -> void:
	body_entered.connect(_on_body_hit)

func set_orbit(start_angle_rad: float, radius: float, dmg: int, speed_deg: float) -> void:
	orbit_angle = start_angle_rad
	orbit_radius = radius
	shard_damage = dmg
	orbit_speed_deg = speed_deg

func _physics_process(delta: float) -> void:
	orbit_angle += deg_to_rad(orbit_speed_deg) * delta
	position = Vector2(cos(orbit_angle), sin(orbit_angle)) * orbit_radius

func _on_body_hit(body: Node) -> void:
	if body == get_parent():
		return
	if body.has_method("take_damage"):
		body.take_damage(shard_damage)
