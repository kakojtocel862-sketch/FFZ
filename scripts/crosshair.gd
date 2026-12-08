extends Control
class_name Crosshair

var spread := 8.0
var color := Color(1, 1, 1, 0.9)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_spread(v: float) -> void:
	spread = v
	queue_redraw()

func set_color(c: Color) -> void:
	color = c
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var g := 4.0
	var l := spread
	draw_line(c + Vector2(0, -g), c + Vector2(0, -g - l), color, 2.0)
	draw_line(c + Vector2(0, g), c + Vector2(0, g + l), color, 2.0)
	draw_line(c + Vector2(-g, 0), c + Vector2(-g - l, 0), color, 2.0)
	draw_line(c + Vector2(g, 0), c + Vector2(g + l, 0), color, 2.0)
	draw_circle(c, 1.6, color)
