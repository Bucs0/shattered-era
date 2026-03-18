## HUD.gd
## Story Mode HUD — HP bar, objective text, companion portraits.
extends CanvasLayer

@onready var hp_bar: ProgressBar = $HPBar
@onready var hp_label: Label = $HPLabel
@onready var objective_label: Label = $ObjectiveLabel
@onready var wave_label: Label = $WaveLabel
@onready var companion_container: HBoxContainer = $CompanionPortraits

func _ready() -> void:
	pass

func update_player_hp(hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_label.text = "%d / %d" % [hp, max_hp]

func set_objective(text: String) -> void:
	objective_label.text = "▶ " + text

func set_wave_text(text: String) -> void:
	wave_label.text = text

func show_companion(portrait_texture: Texture2D) -> void:
	var portrait := TextureRect.new()
	portrait.texture = portrait_texture
	portrait.custom_minimum_size = Vector2(48, 48)
	companion_container.add_child(portrait)
