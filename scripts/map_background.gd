extends Control
## Levande bakgrund bakom reskartan: drivande moln, roterande solstrålar,
## fjärilar som fladdrar, bin som surrar, fåglar som flyger förbi och blommor som vajar.

## "sky" = sol och moln (bakom kartan), "air" = fjärilar, bin och fåglar (framför kartan).
@export var layer: String = "sky"

const SUN_CENTER: Vector2 = Vector2(945, 150)
const CLOUD_PATHS: Array = ["res://images/map/cloud1.png", "res://images/map/cloud2.png"]
const FLOWERS: Array = ["🌷", "🌻", "🌼", "🌸"]

var _time: float = 0.0
var _ready_layout: bool = false
var _rays: TextureRect
var _sun: TextureRect
var _clouds: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _bees: Array[Dictionary] = []
var _flowers: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _bird_timer: float = 3.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _setup() -> void:
	_ready_layout = true
	if layer == "air":
		_setup_air()
		return
	_rays = _texture("res://images/map/sun_rays.png", Vector2(900, 900))
	_rays.position = SUN_CENTER - _rays.size * 0.5
	_rays.pivot_offset = _rays.size * 0.5
	_sun = _texture("res://images/map/sun.png", Vector2(240, 240))
	_sun.position = SUN_CENTER - _sun.size * 0.5
	_sun.pivot_offset = _sun.size * 0.5
	for i in 6:
		var tex_size: Vector2 = Vector2(420, 220) if i % 2 == 0 else Vector2(320, 170)
		var scale_f: float = randf_range(0.55, 1.1)
		var cloud: TextureRect = _texture(str(CLOUD_PATHS[i % 2]), tex_size * scale_f)
		cloud.position = Vector2(randf_range(-200.0, size.x), randf_range(20.0, 470.0))
		cloud.modulate.a = randf_range(0.8, 1.0)
		_clouds.append({"node": cloud, "speed": randf_range(14.0, 38.0) / scale_f * 0.7})


func _setup_air() -> void:
	for i in 0:
		var flower: Label = _emoji(str(FLOWERS[i % FLOWERS.size()]), 74)
		var left: bool = i % 2 == 0
		flower.position = Vector2(randf_range(10.0, 90.0) if left else randf_range(size.x - 170.0, size.x - 90.0), randf_range(size.y * 0.45, size.y - 120.0))
		flower.pivot_offset = Vector2(40, 90)
		_flowers.append({"node": flower, "phase": randf() * TAU})
	for i in 4:
		var b: Label = _emoji("🦋", 76)
		b.position = Vector2(randf_range(60.0, size.x - 120.0), randf_range(size.y * 0.35, size.y - 200.0))
		b.pivot_offset = Vector2(32, 32)
		_butterflies.append({"node": b, "target": _random_meadow_point(), "phase": randf() * TAU, "speed": randf_range(70.0, 120.0)})
	for i in 2:
		var bee: Label = _emoji("🐝", 66)
		bee.position = Vector2(randf_range(80.0, size.x - 160.0), randf_range(size.y * 0.4, size.y - 260.0))
		bee.pivot_offset = Vector2(30, 30)
		_bees.append({"node": bee, "vx": 150.0 if i == 0 else -130.0, "base_y": bee.position.y, "phase": randf() * TAU})



func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not _ready_layout:
		if size.x <= 0.0:
			return
		_setup()
	_time += delta

	if layer == "sky":
		_rays.rotation += delta * 0.09
		_sun.scale = Vector2.ONE * (1.0 + 0.04 * sin(_time * 2.0))

	for c in _clouds:
		var cloud: TextureRect = c["node"]
		cloud.position.x += float(c["speed"]) * delta
		if cloud.position.x > size.x + 40.0:
			cloud.position.x = -cloud.size.x - randf_range(0.0, 200.0)
			cloud.position.y = randf_range(20.0, 470.0)

	for f in _flowers:
		var flower: Label = f["node"]
		flower.rotation = sin(_time * 1.6 + float(f["phase"])) * 0.14

	for b in _butterflies:
		var node: Label = b["node"]
		var target: Vector2 = b["target"]
		var to: Vector2 = target - node.position
		if to.length() < 30.0:
			b["target"] = _random_meadow_point()
		else:
			var step: Vector2 = to.normalized() * float(b["speed"]) * delta
			step.y += sin(_time * 5.0 + float(b["phase"])) * 60.0 * delta
			node.position += step
			var flap: float = 0.45 + 0.55 * absf(sin(_time * 13.0 + float(b["phase"])))
			node.scale = Vector2(flap * (-1.0 if to.x > 0.0 else 1.0), 1.0)

	for bee in _bees:
		var node: Label = bee["node"]
		var vx: float = bee["vx"]
		node.position.x += vx * delta
		node.position.y = float(bee["base_y"]) + sin(_time * 7.0 + float(bee["phase"])) * 26.0
		if node.position.x < 20.0 or node.position.x > size.x - 80.0:
			bee["vx"] = -vx
			bee["base_y"] = randf_range(size.y * 0.4, size.y - 260.0)
		node.scale.x = -1.0 if float(bee["vx"]) > 0.0 else 1.0

	_bird_timer -= delta
	if layer == "air" and _bird_timer <= 0.0:
		_bird_timer = randf_range(5.0, 9.0)
		_spawn_bird()
	for bird in _birds.duplicate():
		var node: Label = bird["node"]
		var vx: float = bird["vx"]
		node.position.x += vx * delta
		node.position.y = float(bird["base_y"]) + sin(_time * 3.0) * 18.0
		node.rotation = sin(_time * 9.0) * 0.12
		if node.position.x < -150.0 or node.position.x > size.x + 150.0:
			_birds.erase(bird)
			node.queue_free()


func _spawn_bird() -> void:
	var from_left: bool = randf() < 0.5
	var bird: Label = _emoji("🐦", 72)
	bird.pivot_offset = Vector2(34, 34)
	bird.position = Vector2(-120.0 if from_left else size.x + 60.0, randf_range(60.0, 420.0))
	bird.scale = Vector2(-1.0 if from_left else 1.0, 1.0)
	_birds.append({"node": bird, "vx": 230.0 if from_left else -230.0, "base_y": bird.position.y})


func _random_meadow_point() -> Vector2:
	return Vector2(randf_range(40.0, size.x - 110.0), randf_range(size.y * 0.32, size.y - 160.0))


func _texture(path: String, tex_size: Vector2) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load(path) as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = tex_size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _emoji(text: String, font_size: int) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l
