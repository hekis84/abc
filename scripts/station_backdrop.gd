extends Control
## Levande bakgrund under stationerna: himmel i stationens färg, drivande moln och kullar.

var tint: Color = Color("48cae4"):
	set(value):
		tint = value
		queue_redraw()

var _clouds: Array[Vector3] = []
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 5:
		_clouds.append(Vector3(randf_range(-200.0, 1100.0), randf_range(80.0, 900.0), randf_range(0.6, 1.2)))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for i in _clouds.size():
		var c: Vector3 = _clouds[i]
		c.x += (18.0 / c.z) * delta
		if c.x > size.x + 260.0:
			c.x = -260.0
			c.y = randf_range(80.0, 900.0)
		_clouds[i] = c
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var top: Color = tint.lightened(0.25)
	var mid: Color = tint.lightened(0.7)
	var steps: int = 24
	for i in steps:
		var t0: float = float(i) / float(steps)
		var t1: float = float(i + 1) / float(steps)
		var col: Color = top.lerp(mid, t0)
		draw_rect(Rect2(0, h * 0.7 * t0, w, h * 0.7 * (t1 - t0) + 1.0), col)
	draw_rect(Rect2(0, h * 0.7, w, h * 0.3), mid)
	# solsken uppe till höger
	draw_circle(Vector2(w - 120.0, 150.0), 190.0, Color(1, 1, 1, 0.18))
	draw_circle(Vector2(w - 120.0, 150.0), 110.0, Color(1, 1, 1, 0.22))
	for c in _clouds:
		_cloud(Vector2(c.x, c.y), 90.0 / c.z)
	_hill(h * 0.78, 70.0, Color("a9de6c"), 0.0)
	_hill(h * 0.86, 60.0, Color("7fcc52"), 1.7)
	_hill(h * 0.93, 45.0, Color("5fb63c"), 3.1)


func _cloud(p: Vector2, s: float) -> void:
	var col: Color = Color(1, 1, 1, 0.85)
	for part in [Vector3(-0.55, 0.1, 0.38), Vector3(-0.15, -0.15, 0.5), Vector3(0.3, -0.05, 0.42), Vector3(0.65, 0.15, 0.3), Vector3(0.0, 0.2, 0.42)]:
		draw_circle(p + Vector2(part.x, part.y) * s, part.z * s, col)


func _hill(y: float, amp: float, col: Color, phase: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(0, size.y))
	var x: float = 0.0
	while x <= size.x + 30.0:
		pts.append(Vector2(x, y + sin(x * 0.006 + phase) * amp))
		x += 30.0
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, col)
