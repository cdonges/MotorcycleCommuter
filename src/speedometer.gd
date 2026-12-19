extends Control

var speed := 0.0:
	set(value):
		speed = value
		queue_redraw()
# The top of the dial, in km/h; faster bikes need a bigger dial.
var max_speed := 140.0:
	set(value):
		max_speed = value
		queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) * 0.44
	draw_circle(center, radius + 9.0, Color(0.03, 0.04, 0.05, 0.90))
	draw_arc(center, radius, deg_to_rad(135), deg_to_rad(405), 60, Color(0.65, 0.69, 0.7), 3.0, true)
	var font := ThemeDB.fallback_font
	for value in range(0, int(max_speed) + 1, 20):
		var angle := deg_to_rad(135.0 + 270.0 * value / max_speed)
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(center + direction * (radius - 2), center + direction * (radius - 13), Color.WHITE, 2.0, true)
		var label := str(value)
		var label_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		draw_string(font, center + direction * (radius - 28) + Vector2(-label_size.x / 2, 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	var needle_angle := deg_to_rad(135.0 + 270.0 * clampf(speed, 0, max_speed) / max_speed)
	draw_line(center, center + Vector2(cos(needle_angle), sin(needle_angle)) * (radius - 18), Color(1.0, 0.22, 0.14), 3.5, true)
	draw_circle(center, 5, Color(0.9, 0.9, 0.9))
	draw_string(font, center + Vector2(-20, 26), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
