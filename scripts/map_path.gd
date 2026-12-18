extends Control
## Ritar reskartans slingrande stig genom stationerna.
## Klarad del: guld (fram till `progress`, i stationsindex – kan vara t.ex. 2.4 under animering).
## Resten: vita prickar. Stationsnoderna läggs som barn ovanpå stigen.

var points: PackedVector2Array = PackedVector2Array()
## Index för stationen som är på tur.
var reached_index: int = 0:
	set(value):
		reached_index = value
		progress = float(value)
## Hur långt den gula stigen är ritad, i stationsindex.
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()

const ROAD_EDGE: Color = Color("d9b46f")
const ROAD: Color = Color("f6e2b3")
const DONE: Color = Color("ffb703")
const DONE_EDGE: Color = Color("e07a00")

var _curve: Curve2D
var _offsets: PackedFloat32Array = PackedFloat32Array()


func _build_curve() -> void:
	_curve = Curve2D.new()
	var count: int = points.size()
	for i in count:
		var handle: Vector2 = Vector2(0, 150)
		_curve.add_point(points[i], -handle if i > 0 else Vector2.ZERO, handle if i < count - 1 else Vector2.ZERO)
	_offsets = PackedFloat32Array()
	for p in points:
		_offsets.append(_curve.get_closest_offset(p))


## Avstånd längs stigen för ett (bråk-)stationsindex.
func offset_at(t: float) -> float:
	if _curve == null or _curve.point_count != points.size():
		_build_curve()
	var i: int = clampi(int(floor(t)), 0, _offsets.size() - 1)
	var j: int = mini(i + 1, _offsets.size() - 1)
	return lerpf(_offsets[i], _offsets[j], clampf(t - float(i), 0.0, 1.0))


## Punkt på stigen för ett (bråk-)stationsindex.
func point_at(t: float) -> Vector2:
	var off: float = offset_at(t)
	return _curve.sample_baked(off)


func _draw() -> void:
	if points.size() < 2:
		return
	if _curve == null or _curve.point_count != points.size():
		_build_curve()
	var line: PackedVector2Array = _curve.tessellate(6, 3)
	draw_polyline(line, ROAD_EDGE, 92.0, true)
	draw_polyline(line, ROAD, 74.0, true)
	var done_to: float = offset_at(progress)
	if done_to > 1.0:
		var done_line: PackedVector2Array = PackedVector2Array()
		var d: float = 0.0
		while d < done_to:
			done_line.append(_curve.sample_baked(d))
			d += 8.0
		done_line.append(_curve.sample_baked(done_to))
		draw_polyline(done_line, DONE_EDGE, 34.0, true)
		draw_polyline(done_line, DONE, 24.0, true)
		draw_circle(_curve.sample_baked(done_to), 17.0, DONE)
	var length: float = _curve.get_baked_length()
	var dot: float = done_to + 60.0
	while dot < length:
		draw_circle(_curve.sample_baked(dot), 8.0, Color(1, 1, 1, 0.95))
		dot += 44.0
