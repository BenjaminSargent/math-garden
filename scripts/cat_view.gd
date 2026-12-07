class_name CatView
extends Control
## Biscuit on screen: animates her, moves her mouth while the voice is speaking,
## shows a speech bubble, and reports taps. Her feet sit at the bottom middle.

signal tapped

var cat_scale := 1.0
var mood := "idle"
var tool := ""
## Which side of her head the speech bubble goes (1 = right, -1 = left).
var bubble_side := 1.0
var t := 0.0
var _mood_until := 0.0
var _bubble := ""
var _bubble_until := 0.0
var _bubble_born := 0.0


static func make(px_scale: float, tappable := false) -> CatView:
	var c := CatView.new()
	c.cat_scale = px_scale
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # she is pixel art: keep it crisp
	c.mouse_filter = Control.MOUSE_FILTER_STOP if tappable else Control.MOUSE_FILTER_IGNORE
	return c


## Shows a mood (happy, cheer, wave, encourage, think) for a while, then back to idle.
func react(m: String, secs := 1.6) -> void:
	mood = m
	_mood_until = t + secs


func bubble(text: String, secs := 3.5) -> void:
	_bubble = text
	_bubble_born = t
	_bubble_until = t + secs


## Says a line out loud and shows it in her bubble.
func speak(text: String, secs := 3.5, force := false) -> void:
	Game.say(text, force)
	bubble(text, secs)


func _process(delta: float) -> void:
	t += delta
	if mood != "idle" and t > _mood_until:
		mood = "idle"
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		accept_event()
		tapped.emit()


func head_top() -> Vector2:
	return Vector2(size.x / 2, size.y - 150 * cat_scale)


func _draw() -> void:
	var feet := Vector2(size.x / 2, size.y - 4 * cat_scale)
	Cat.draw(self, feet, cat_scale, t, {
		"mood": mood, "talk": Game.is_speaking(), "wear": Game.cat_wear(), "tool": tool,
	})
	if _bubble != "" and t < _bubble_until:
		_draw_bubble()


func _draw_bubble() -> void:
	var font := get_theme_default_font()
	var fs := 24
	var width := 270.0
	var text_size := font.get_multiline_string_size(_bubble, HORIZONTAL_ALIGNMENT_CENTER, width, fs)
	var pad := Vector2(18, 12)
	var box_size := text_size + pad * 2
	var head := head_top() + Vector2(bubble_side * 46 * cat_scale, 22 * cat_scale)
	var pos := head + Vector2(bubble_side * 22 if bubble_side > 0 else -22 - box_size.x, -box_size.y - 8)
	var pop := clampf((t - _bubble_born) / 0.25, 0.0, 1.0)
	var fade := clampf((_bubble_until - t) / 0.4, 0.0, 1.0)
	var a := minf(pop, fade)
	draw_set_transform(head, 0.0, Vector2.ONE * (0.7 + 0.3 * pop))
	var local := pos - head
	var tip := PackedVector2Array([Vector2.ZERO, local + Vector2(box_size.x * (0.2 if bubble_side > 0 else 0.8) - 14, box_size.y - 4),
		local + Vector2(box_size.x * (0.2 if bubble_side > 0 else 0.8) + 14, box_size.y - 4)])
	var st := Game.style(Color(1, 1, 1, 0.97 * a), 22, 3, Color(0.6, 0.45, 0.3, a))
	draw_colored_polygon(tip, Color(0.6, 0.45, 0.3, a))
	draw_style_box(st, Rect2(local, box_size))
	var tip_in := PackedVector2Array([Vector2(bubble_side * 4, -4), tip[1] + Vector2(3, -3), tip[2] + Vector2(-3, -3)])
	draw_colored_polygon(tip_in, Color(1, 1, 1, 0.97 * a))
	draw_multiline_string(font, local + pad + Vector2(0, fs * 0.95), _bubble, HORIZONTAL_ALIGNMENT_CENTER,
		text_size.x + 1, fs, -1, Color(0.27, 0.18, 0.12, a))
	draw_set_transform(Vector2.ZERO)
