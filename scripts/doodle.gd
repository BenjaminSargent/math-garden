class_name Doodle
extends Control
## A little Control that draws whatever its `painter` callable draws: painter(self, time).

var painter: Callable
var t := 0.0


static func make(fn: Callable, min_size := Vector2.ZERO) -> Doodle:
	var d := Doodle.new()
	d.painter = fn
	d.custom_minimum_size = min_size
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if painter.is_valid():
		painter.call(self, t)
