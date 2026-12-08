extends Control
## The title card shown when the game opens: the name, who made it, and "tap to start".
## Her first tap also lets the iPad play sound.

signal start

var t := 0.0
var _cat: CatView
var _tap_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func _process(delta: float) -> void:
	t += delta
	if _tap_label:
		_tap_label.modulate.a = 0.65 + 0.35 * sin(t * 3.0)
	queue_redraw()


func _draw() -> void:
	Art.backdrop(self, size, t, 230)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		accept_event()
		Game.play("tap")
		start.emit()


func _build() -> void:
	var title := Game.label("Math Garden", 96, Color.WHITE, Color("#2e7d32"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Game.place(title, Control.PRESET_CENTER_TOP, Vector2(-400, 60), Vector2(800, 120))
	add_child(title)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Game.style(Color("#fffaf0"), 36, 6, Color("#c77dff")))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.place(card, Control.PRESET_CENTER, Vector2(-330, -150), Vector2(660, 0))
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	for row: Array in [
		["Made by Penny and Dad", 48, Color("#e8436b")],
		["Biscuit designed by Penny", 34, Color("#9b5de5")],
		["Ideas and testing by Penny", 34, Color("#9b5de5")],
		["Built by Dad, with help from Claude", 26, Color("#2b4a6b")],
		["Pixel art made with PixelLab", 26, Color("#2b4a6b")],
	]:
		var l := Game.label(row[0], row[1], row[2], Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)

	_cat = CatView.make(1.4)
	Game.place(_cat, Control.PRESET_BOTTOM_LEFT, Vector2(40, -260), Vector2(220, 250))
	_cat.react("wave", 3.0)
	add_child(_cat)

	_tap_label = Game.label("Tap to start!", 52, Color.WHITE, Color("#ff7a59"))
	_tap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tap_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.place(_tap_label, Control.PRESET_CENTER_BOTTOM, Vector2(-300, -140), Vector2(600, 80))
	add_child(_tap_label)

	var ver := Game.label("v" + Game.version(), 20, Color.WHITE, Color(0.2, 0.3, 0.4))
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.place(ver, Control.PRESET_BOTTOM_RIGHT, Vector2(-110, -40), Vector2(100, 30))
	add_child(ver)
