extends Control
## Ritar reskartans slingrande stig genom stationerna.
## Klarad del: guld. Resten: vita prickar. Stationsnoderna läggs som barn ovanpå stigen.

var points: PackedVector2Array = PackedVector2Array()
## Index för stationen som är på tur (stigen är guld fram hit).
var reached_index: int = 0

const ROAD_EDGE: Color = Color("d9b46f")
const ROAD: Color = Color("f6e2b3")
const DONE: Color = Color("ffb703")
const DONE_EDGE: Color = Color("e07a00")


func _curve(count: int) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	for i in count:
		var handle: Vector2 = Vector2(0, 150)
		curve.add_point(points[i], -handle if i > 0 else Vector2.ZERO, handle if i < count - 1 else Vector2.ZERO)
	return curve


func _draw() -> void:
	if points.size() < 2:
		return
	var full: Curve2D = _curve(points.size())
	var line: PackedVector2Array = full.tessellate(6, 3)
	draw_polyline(line, ROAD_EDGE, 92.0, true)
	draw_polyline(line, ROAD, 74.0, true)
	var reached: int = clampi(reached_index, 0, points.size() - 1)
	if reached > 0:
		var done_line: PackedVector2Array = _curve(reached + 1).tessellate(6, 3)
		draw_polyline(done_line, DONE_EDGE, 34.0, true)
		draw_polyline(done_line, DONE, 24.0, true)
	var start: float = full.get_closest_offset(points[reached])
	var length: float = full.get_baked_length()
	var d: float = start + 60.0
	while d < length:
		draw_circle(full.sample_baked(d), 8.0, Color(1, 1, 1, 0.95))
		d += 44.0
