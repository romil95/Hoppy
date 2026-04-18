extends Control

# kind = "tick" (green check) or "cross" (red X)
var kind: String = "tick"


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var w := 10.0
	if kind == "tick":
		var c := Color(0.1, 0.85, 0.25)
		draw_line(Vector2(-42, 0), Vector2(-12, 32), c, w, true)
		draw_line(Vector2(-12, 32), Vector2(48, -36), c, w, true)
	else:
		var c := Color(0.95, 0.15, 0.15)
		draw_line(Vector2(-34, -34), Vector2(34, 34), c, w, true)
		draw_line(Vector2(34, -34), Vector2(-34, 34), c, w, true)
