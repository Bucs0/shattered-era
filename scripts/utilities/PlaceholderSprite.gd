## PlaceholderSprite.gd
## Draws a colored rectangle with a name label — used until real sprites are ready.
## Attach to a Node2D child of any fighter. Set body_color and label_text in Inspector.
extends Node2D

@export var body_color: Color = Color(0.4, 0.4, 1.0, 1.0)
@export var label_text: String = "Fighter"
@export var width: float = 36.0
@export var height: float = 80.0

## Mimic the AnimatedSprite2D API so FighterBase doesn't crash
var flip_h: bool = false :
	set(v):
		flip_h = v
		queue_redraw()

## Called by FighterBase — just ignore animation names, we redraw the rect
func play(_anim_name: String = "") -> void:
	pass

## SpriteFrames stub so _safe_play() check doesn't crash
var sprite_frames: Object = null

func _draw() -> void:
	var x := -width / 2.0
	# Body rectangle
	draw_rect(Rect2(x, -height, width, height), body_color)
	# Darker outline
	draw_rect(Rect2(x, -height, width, height), body_color.darkened(0.35), false, 2.0)
	# Eyes
	var eye_y := -height + 14.0
	var eye_color := Color.WHITE
	var eye_rx := (width * 0.18) * (-1.0 if flip_h else 1.0)
	draw_circle(Vector2(eye_rx, eye_y), 4.0, eye_color)
	draw_circle(Vector2(eye_rx * 2.6, eye_y), 4.0, eye_color)
	# Pupils
	var pupil_offset := Vector2(1.0 if not flip_h else -1.0, 1.0)
	draw_circle(Vector2(eye_rx, eye_y) + pupil_offset, 2.0, Color.BLACK)
	draw_circle(Vector2(eye_rx * 2.6, eye_y) + pupil_offset, 2.0, Color.BLACK)

func _ready() -> void:
	queue_redraw()
	# Name label floating above
	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-60, -height - 22)
	lbl.custom_minimum_size = Vector2(120, 20)
	lbl.add_theme_color_override("font_color", body_color.lightened(0.3))
	lbl.add_theme_font_size_override("font_size", 12)
	add_child(lbl)
