## DialogueManager.gd
## Autoload singleton — pure script, no .tscn needed.
## Register as: DialogueManager = *res://scripts/managers/DialogueManager.gd
extends CanvasLayer

signal dialogue_finished

# ─── Nodes built at runtime ───────────────────────────────────────────────────
var _panel: PanelContainer = null
var _speaker_label: Label = null
var _text_label: RichTextLabel = null
var _continue_hint: Label = null
var _typewriter_timer: Timer = null

# ─── State ────────────────────────────────────────────────────────────────────
var _lines: Array[String] = []
var _current_index: int = 0
var _full_text: String = ""
var _displayed_chars: int = 0
var _is_typing: bool = false
var _callback: Callable
var _active: bool = false

const TYPEWRITER_SPEED: float = 0.03

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_top    = -160.0
	_panel.offset_bottom = 0.0
	_panel.visible       = false
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_panel.add_child(vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1))
	_speaker_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_speaker_label)

	_text_label = RichTextLabel.new()
	_text_label.custom_minimum_size = Vector2(0, 72)
	_text_label.bbcode_enabled  = true
	_text_label.scroll_active   = false
	_text_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_text_label)

	_continue_hint = Label.new()
	_continue_hint.text = "▶  Press [J] or [A] to continue"
	_continue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_continue_hint.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65, 1))
	_continue_hint.add_theme_font_size_override("font_size", 12)
	_continue_hint.visible = false
	vbox.add_child(_continue_hint)

	_typewriter_timer = Timer.new()
	_typewriter_timer.wait_time = TYPEWRITER_SPEED
	_typewriter_timer.one_shot  = false
	_typewriter_timer.timeout.connect(_tick)
	add_child(_typewriter_timer)

# ─── Public API ───────────────────────────────────────────────────────────────

## Show dialogue lines. Optional callback runs when finished.
func show_lines(dialogue: Array[String], callback: Callable = Callable()) -> void:
	_lines         = dialogue
	_current_index = 0
	_callback      = callback
	_active        = true
	_panel.visible = true
	get_tree().paused = true
	_show_line(0)

## Close dialogue early (renamed from hide() to avoid CanvasLayer conflict)
func close_dialogue() -> void:
	_finish()

# ─── Internal ─────────────────────────────────────────────────────────────────
func _show_line(idx: int) -> void:
	if idx >= _lines.size():
		_finish()
		return
	var raw := _lines[idx]
	if ":" in raw:
		var parts := raw.split(":", false, 1)
		_speaker_label.text = parts[0].strip_edges()
		_full_text = parts[1].strip_edges() if parts.size() > 1 else ""
	else:
		_speaker_label.text = ""
		_full_text = raw
	_text_label.text   = ""
	_displayed_chars   = 0
	_is_typing         = true
	_continue_hint.visible = false
	_typewriter_timer.start()

func _tick() -> void:
	if _displayed_chars < _full_text.length():
		_displayed_chars += 1
		_text_label.text = _full_text.substr(0, _displayed_chars)
	else:
		_is_typing = false
		_typewriter_timer.stop()
		_continue_hint.visible = true

func _input(event: InputEvent) -> void:
	if not _active or _panel == null or not _panel.visible:
		return
	if event.is_action_just_pressed("ui_accept") or event.is_action_just_pressed("p1_attack_light"):
		if _is_typing:
			_typewriter_timer.stop()
			_text_label.text   = _full_text
			_displayed_chars   = _full_text.length()
			_is_typing         = false
			_continue_hint.visible = true
		else:
			_current_index += 1
			_show_line(_current_index)

func _finish() -> void:
	_active = false
	if _panel:
		_panel.visible = false
	get_tree().paused = false
	dialogue_finished.emit()
	if _callback.is_valid():
		_callback.call()
