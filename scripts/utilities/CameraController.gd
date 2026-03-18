## CameraController.gd
## Story Mode camera — follows the player with smooth lerp.
## For VS Mode, keeps both fighters in frame by zooming out dynamically.
extends Camera2D

@export var mode: String = "story"       # "story" or "vs"
@export var lerp_speed: float = 5.0
@export var vs_padding: float = 200.0    # Extra space around fighters in VS mode
@export var min_zoom: float = 0.6
@export var max_zoom: float = 1.0

var story_target: Node2D = null
var vs_targets: Array = []

# Screen shake
var shake_strength: float = 0.0
var shake_decay: float = 8.0

func _ready() -> void:
	if mode == "story":
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			story_target = players[0]
	elif mode == "vs":
		vs_targets = get_tree().get_nodes_in_group("p1") + get_tree().get_nodes_in_group("p2")

func _process(delta: float) -> void:
	# Screen shake
	if shake_strength > 0:
		offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)
		shake_strength = max(0.0, shake_strength - shake_decay * delta)
	else:
		offset = Vector2.ZERO

	if mode == "story":
		_update_story(delta)
	elif mode == "vs":
		_update_vs(delta)

func _update_story(delta: float) -> void:
	if story_target == null or not is_instance_valid(story_target):
		return
	global_position = global_position.lerp(story_target.global_position, lerp_speed * delta)

func _update_vs(delta: float) -> void:
	# Remove dead/invalid targets
	vs_targets = vs_targets.filter(func(t): return is_instance_valid(t))
	if vs_targets.size() == 0:
		return

	# Find midpoint between all fighters
	var mid := Vector2.ZERO
	for t in vs_targets:
		mid += t.global_position
	mid /= vs_targets.size()
	global_position = global_position.lerp(mid, lerp_speed * delta)

	# Adjust zoom so both fighters stay visible
	if vs_targets.size() >= 2:
		var dist: float = vs_targets[0].global_position.distance_to(vs_targets[1].global_position)
		var target_zoom: float = clamp(
			get_viewport_rect().size.x / (dist + vs_padding * 2.0),
			min_zoom,
			max_zoom
		)
		zoom = zoom.lerp(Vector2(target_zoom, target_zoom), lerp_speed * delta)

## Call this to trigger a screen shake (e.g. on boss special attack)
func shake(strength: float = 8.0) -> void:
	shake_strength = strength
