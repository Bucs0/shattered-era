## EndingScreen.gd
## Shown after completing Story Mode — plays credits roll then returns to main menu.
extends Control

@onready var title_label: Label = $TitleLabel
@onready var message_label: RichTextLabel = $MessageLabel
@onready var credits_scroll: VBoxContainer = $CreditsScroll
@onready var scroll_container: ScrollContainer = $ScrollContainer
@onready var main_menu_button: Button = $MainMenuButton
@onready var scroll_timer: Timer = $ScrollTimer

const GOOD_ENDING_TEXT: String = """[center][b]SHATTERED ERA: BATTLE WORLD[/b]

The timeline is whole.
Mitchell Cassidy returned the Fission Orb to the present,
sealing the fractures across history.

The warriors he met — Lapu-Lapu, Blackbeard, Musashi,
Caesar, Thutmose — faded back to their own eras,
their stories unbroken.

And Victor Mortis, pulled from the edge,
faces the world he nearly destroyed
with a chance to rebuild.

[i]"History is not ours to own. Only to witness."[/i]
— Mitchell Cassidy[/center]"""

const NEUTRAL_ENDING_TEXT: String = """[center][b]SHATTERED ERA: BATTLE WORLD[/b]

The timeline sealed.
But at a cost Mitchell will carry forever.

[i]"Some fractures don't fully heal."[/i][/center]"""

func _ready() -> void:
	main_menu_button.pressed.connect(_on_main_menu)
	scroll_timer.timeout.connect(_scroll_credits)

	# Choose text based on whether Victor was saved
	if "victor" in GameManager.companions:
		message_label.text = GOOD_ENDING_TEXT
		title_label.text = "✦ GOOD ENDING ✦"
	else:
		message_label.text = NEUTRAL_ENDING_TEXT
		title_label.text = "THE END"

	_build_credits()
	scroll_timer.start(0.05)

func _build_credits() -> void:
	var credits: Array[String] = [
		"",
		"── CREDITS ──",
		"",
		"Game Design & Story",
		"Arevalo, JohnRobert L.",
		"Bucao, Mark Jade",
		"Bande, Numer Jan Torres",
		"Abaya, Nathaniel",
		"",
		"Built with Godot Engine 4.6",
		"",
		"Characters inspired by real historical figures.",
		"This is a work of fiction.",
		"",
		"Thank you for playing",
		"SHATTERED ERA: BATTLE WORLD",
		"",
		"",
	]
	for line in credits:
		var lbl := Label.new()
		lbl.text = line
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		credits_scroll.add_child(lbl)

func _scroll_credits() -> void:
	scroll_container.scroll_vertical += 1

func _on_main_menu() -> void:
	scroll_timer.stop()
	GameManager.go_to_main_menu()
