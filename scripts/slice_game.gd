extends MiniGameBase
## Minispel 4b – "Prit shkronjat" (Fruit Ninja-stil): svep över rätt bokstäver och frukter som kastas upp.

const GRAVITY: float = 1500.0
const SLICE_RADIUS: float = 82.0
const TRAIL_LIFETIME: float = 0.18

@onready var playfield: Control = %Playfield
@onready var trail: Line2D = %Trail

var _items: Array[Dictionary] = []
var _trail_points: Array[Vector2] = []
var _trail_times: Array[float] = []
var _pressing: bool = false
var _wave_timer: float = 0.6
var _playing: bool = false


func _verb() -> String:
	return "Prit"


func _begin() -> void:
	_make_background(Color("3a2d7a"), Color("ff8fab"))
	await get_tree().process_frame
	_playing = true


func _process(delta: float) -> void:
	if not _playing:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	while not _trail_times.is_empty() and now - _trail_times[0] > TRAIL_LIFETIME:
		_trail_times.pop_front()
		_trail_points.pop_front()
	trail.points = PackedVector2Array(_trail_points)
	if finished:
		return
	var d: float = delta * speed
	_wave_timer -= delta
	if _wave_timer <= 0.0 and not _round_pause:
		# senare omgångar: fler föremål i varje kast
		var diff: float = difficulty()
		var count: int = 1 if randf() < lerpf(0.45, 0.15, diff) else (2 if randf() < lerpf(0.75, 0.5, diff) else 3)
		for i in count:
			_throw()
		_wave_timer = randf_range(1.15, 1.6) / speed
	for item in _items.duplicate():
		var node: Control = item["node"]
		var vel: Vector2 = item["vel"]
		vel.y += GRAVITY * d
		item["vel"] = vel
		node.position += vel * d
		node.rotation += float(item["spin"]) * d
		if vel.y > 0.0 and node.position.y > size.y + 60.0:
			_items.erase(item)
			node.queue_free()


func _on_new_round() -> void:
	for item in _items:
		var node: Control = item["node"]
		var tw: Tween = node.create_tween().set_parallel(true)
		tw.tween_property(node, "scale", Vector2.ZERO, 0.25)
		tw.tween_property(node, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(node.queue_free)
	_items.clear()
	_wave_timer = 1.4


func _throw() -> void:
	var token: Control = _make_token(_pick_item())
	var start: Vector2 = Vector2(randf_range(80.0, size.x - TOKEN_SIZE - 80.0), size.y + 10.0)
	var apex_y: float = randf_range(470.0, size.y * 0.5)
	var rise: float = start.y - apex_y
	var vy: float = -sqrt(2.0 * GRAVITY * rise)
	var to_center: float = signf(size.x * 0.5 - start.x - TOKEN_SIZE * 0.5)
	var vx: float = to_center * randf_range(40.0, 200.0)
	token.position = start
	playfield.add_child(token)
	_items.append({"node": token, "vel": Vector2(vx, vy), "spin": randf_range(-1.5, 1.5), "hit": false})


func _input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		_pressing = touch.pressed
		if touch.pressed:
			_add_point(touch.position)
	elif event is InputEventScreenDrag:
		_add_point((event as InputEventScreenDrag).position)
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_add_point((event as InputEventMouseMotion).position)


func _add_point(p: Vector2) -> void:
	if not _trail_points.is_empty():
		_check_slice(_trail_points[_trail_points.size() - 1], p)
	_trail_points.append(p)
	_trail_times.append(Time.get_ticks_msec() / 1000.0)


## Kollar om svepet a→b går genom något föremål.
func _check_slice(a: Vector2, b: Vector2) -> void:
	if finished or a.distance_to(b) < 3.0:
		return
	for item in _items.duplicate():
		if bool(item["hit"]):
			continue
		var node: Control = item["node"]
		var center: Vector2 = node.position + Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
		if Geometry2D.get_closest_point_to_segment(center, a, b).distance_to(center) < SLICE_RADIUS:
			_slice(item, center, (b - a).normalized())


func _slice(item: Dictionary, center: Vector2, direction: Vector2) -> void:
	var node: Control = item["node"]
	var ok: bool = _handle_item(str(node.get_meta("text")), str(node.get_meta("kind")), center)
	if ok:
		_items.erase(item)
		_split(node, direction)
	else:
		item["hit"] = true
		var tw: Tween = create_tween()
		tw.tween_property(node, "modulate", Color(1, 0.5, 0.5), 0.08)
		tw.tween_property(node, "rotation", node.rotation + 0.5, 0.08)
		tw.tween_property(node, "rotation", node.rotation - 0.5, 0.08)
		tw.tween_property(node, "modulate", Color(1, 1, 1, 0.6), 0.2)


## Klyver brickan i två halvor som flyger isär.
func _split(node: Control, direction: Vector2) -> void:
	var half_w: float = TOKEN_SIZE * 0.5
	for side in [-1.0, 1.0]:
		var clip: Control = Control.new()
		clip.clip_contents = true
		clip.size = Vector2(half_w, TOKEN_SIZE)
		clip.position = node.position + Vector2(0.0 if side < 0.0 else half_w, 0.0)
		clip.pivot_offset = Vector2(half_w * 0.5, TOKEN_SIZE * 0.5)
		clip.rotation = node.rotation
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var copy: Control = node.duplicate() as Control
		copy.rotation = 0.0
		copy.position = Vector2(0.0 if side < 0.0 else -half_w, 0.0)
		clip.add_child(copy)
		playfield.add_child(clip)
		var away: Vector2 = Vector2(-direction.y, direction.x) * side * 150.0 + Vector2(0, 260)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(clip, "position", clip.position + away, 0.6).set_ease(Tween.EASE_IN)
		tw.tween_property(clip, "rotation", clip.rotation + side * 1.4, 0.6)
		tw.tween_property(clip, "modulate:a", 0.0, 0.6).set_delay(0.15)
		tw.chain().tween_callback(clip.queue_free)
	node.queue_free()
