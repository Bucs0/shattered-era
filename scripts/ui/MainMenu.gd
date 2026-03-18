## MainMenu.gd
## Story Mode (coming soon), Versus Mode (1v1 / 2v2 / 4FFA), Training, Options.
extends Control

@onready var main_panel:     Control = $MainPanel
@onready var vs_panel:       Control = $VSPanel
@onready var training_panel: Control = $TrainingPanel
@onready var options_panel:  Control = $OptionsPanel
@onready var coming_soon_popup: Control = $ComingSoonPopup

@onready var stock_option:  OptionButton = $VSPanel/PanelInner/StockOption
@onready var timer_option:  OptionButton = $VSPanel/PanelInner/TimerOption
@onready var master_slider: HSlider = $OptionsPanel/PanelInner/MasterSlider
@onready var sfx_slider:    HSlider = $OptionsPanel/PanelInner/SFXSlider
@onready var music_slider:  HSlider = $OptionsPanel/PanelInner/MusicSlider

func _ready() -> void:
	_show_main()
	_populate_vs_options()

func _show_main() -> void:
	for p in [main_panel, vs_panel, training_panel, options_panel, coming_soon_popup]:
		if p: p.visible = false
	main_panel.visible = true

# ─── Main buttons ─────────────────────────────────────────────────────────────
func _on_story_btn_pressed() -> void:
	coming_soon_popup.visible = true

func _on_coming_soon_ok_pressed() -> void:
	coming_soon_popup.visible = false

func _on_vs_btn_pressed() -> void:
	main_panel.visible = false
	vs_panel.visible = true

func _on_training_btn_pressed() -> void:
	main_panel.visible = false
	training_panel.visible = true

func _on_options_btn_pressed() -> void:
	main_panel.visible = false
	options_panel.visible = true

func _on_quit_btn_pressed() -> void:
	get_tree().quit()

# ─── VS Mode ──────────────────────────────────────────────────────────────────
func _populate_vs_options() -> void:
	if not stock_option or not timer_option:
		return
	stock_option.clear()
	stock_option.add_item("1 Stock",  0)
	stock_option.add_item("2 Stocks", 1)
	stock_option.add_item("3 Stocks", 2)
	stock_option.add_item("4 Stocks", 3)
	stock_option.selected = 2   # default 3 stocks

	timer_option.clear()
	timer_option.add_item("60 sec",   0)
	timer_option.add_item("90 sec",   1)
	timer_option.add_item("Infinite", 2)
	timer_option.selected = 1

func _apply_vs_settings() -> void:
	GameManager.stock_count = stock_option.selected + 1
	var timer_map := [
		GameManager.TimerSetting.SIXTY,
		GameManager.TimerSetting.NINETY,
		GameManager.TimerSetting.INFINITE,
	]
	GameManager.vs_timer = timer_map[timer_option.selected]

func _on_btn_1v1_pressed() -> void:
	_apply_vs_settings()
	GameManager.match_type = GameManager.MatchType.ONE_VS_ONE
	GameManager.go_to_character_select()

func _on_btn_2v2_pressed() -> void:
	_apply_vs_settings()
	GameManager.match_type = GameManager.MatchType.TWO_VS_TWO
	GameManager.go_to_character_select()

func _on_btn_4ffa_pressed() -> void:
	_apply_vs_settings()
	GameManager.match_type = GameManager.MatchType.FOUR_FREE_FOR_ALL
	GameManager.go_to_character_select()

func _on_vs_back_pressed() -> void:
	vs_panel.visible = false
	main_panel.visible = true

# ─── Training ─────────────────────────────────────────────────────────────────
func _on_training_start_pressed() -> void:
	GameManager.stock_count = 99
	GameManager.vs_timer = GameManager.TimerSetting.INFINITE
	GameManager.match_type = GameManager.MatchType.ONE_VS_ONE
	GameManager.go_to_character_select()

func _on_training_back_pressed() -> void:
	training_panel.visible = false
	main_panel.visible = true

# ─── Options ─────────────────────────────────────────────────────────────────
func _on_master_slider_value_changed(value: float) -> void:
	GameManager.master_volume = value
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0: AudioServer.set_bus_volume_db(idx, linear_to_db(value))

func _on_sfx_slider_value_changed(value: float) -> void:
	GameManager.sfx_volume = value
	var idx := AudioServer.get_bus_index("SFX")
	if idx >= 0: AudioServer.set_bus_volume_db(idx, linear_to_db(value))

func _on_music_slider_value_changed(value: float) -> void:
	GameManager.music_volume = value
	var idx := AudioServer.get_bus_index("Music")
	if idx >= 0: AudioServer.set_bus_volume_db(idx, linear_to_db(value))

func _on_options_back_pressed() -> void:
	options_panel.visible = false
	main_panel.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_just_pressed("ui_cancel"):
		if coming_soon_popup.visible:
			coming_soon_popup.visible = false
		elif not main_panel.visible:
			for p in [vs_panel, training_panel, options_panel]:
				p.visible = false
			main_panel.visible = true
