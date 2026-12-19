extends MiniGameBase
## Minispel 4c – "Kërcimi i Arushës": Arusha hoppar automatiskt mellan plattformar (som Doodle Jump).
## Håll på vänster/höger halva av skärmen för att styra. Faller hon studsar hon upp från säkerhetsmattan.

const GRAVITY: float = 1750.0
const JUMP_VELOCITY: float = -1380.0
const MAT_BOUNCE: float = -1650.0
const MOVE_SPEED: float = 1100.0
const MAT_HEIGHT: float = 250.0
const PICKUP_DISTANCE: float = 150.0
const MAGNET_DISTANCE: float = 260.0
const LAND_MARGIN: float = 60.0

@onready var world: Control = %World
@onready var arusha: Control = %Arusha
@onready var mat: Control = %SafetyMat
@onready var left_button: Control = %LeftButton
@onready var right_button: Control = %RightButton

var _vel: Vector2 = Vector2.ZERO
var _platforms: Array[Control] = []
var _tokens: Array[Control] = []
var _highest_y: float = 0.0
var _touch_dirs: Dictionary = {}
## Fingrets x-position (Arusha glider dit). -1 = inget finger.
var _finger_x: float = -1.0
var _missing_time: float = 0.0
var _playing: bool = false
## Sätts av automatiska tester för att styra utan pekskärm.
var test_dir: float = 0.0


func _verb() -> String:
	return "Mblidh"


func _begin() -> void:
	penalize_wrong = false
	_make_background(Color("8ed6ff"), Color("e8fbff"))
	var backdrop: Control = (load("res://scripts/station_backdrop.gd") as GDScript).new() as Control
	backdrop.set("tint", Color("4cc9f0"))
	add_child(backdrop)
	move_child(backdrop, 1)
	await get_tree().process_frame
	var ground_y: float = size.y - MAT_HEIGHT - 160.0
	arusha.position = Vector2(size.x * 0.5 - arusha.size.x * 0.5, ground_y - arusha.size.y)
	_add_platform(size.x * 0.5 - 200.0, ground_y, 400.0, false)
	_highest_y = ground_y
	while _highest_y > -size.y:
		_spawn_row()
	_vel.y = JUMP_VELOCITY
	ArushaAvatar.dress(arusha, LevelManager.equipped)
	if _info != null:
		_info.text = "👆 Lëviz gishtin majtas ose djathtas"
	_playing = true


func _spawn_row() -> void:
	_highest_y -= randf_range(185.0, 225.0) * clampf(speed, 0.85, 1.1)
	# senare omgångar: smalare plattformar
	var shrink: float = 45.0 * float(round_index)
	var w: float = randf_range(320.0 - shrink, 420.0 - shrink)
	# nästa plattform aldrig för långt i sidled från förra
	var prev_x: float = _platforms[_platforms.size() - 1].position.x if not _platforms.is_empty() else size.x * 0.5
	var x: float = clampf(prev_x + randf_range(-380.0, 380.0), 30.0, size.x - w - 30.0)
	# från omgång 2 glider en del plattformar i sidled (de bär inga bokstäver)
	var moving: bool = round_index >= 1 and randf() < 0.22 * float(round_index)
	_add_platform(x, _highest_y, w, randf() < 0.7 and not moving)
	if moving:
		var p: Control = _platforms[_platforms.size() - 1]
		p.set_meta("move_x", x)
		p.set_meta("move_amp", minf(160.0, minf(x - 20.0, size.x - w - 20.0 - x) + 120.0))
		p.set_meta("move_phase", randf() * TAU)
		(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("f9c74f")


func _add_platform(x: float, y: float, w: float, with_item: bool) -> void:
	var p: Panel = Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, 46.0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = _flat(Color("6cc644"), 23, 16, Color("8d5a2b"))
	sb.border_width_top = 6
	sb.border_color = Color("8d5a2b")
	p.add_theme_stylebox_override("panel", sb)
	world.add_child(p)
	_platforms.append(p)
	if with_item:
		var token: Control = _make_token(_pick_item())
		token.position = Vector2(x + w * 0.5 - TOKEN_SIZE * 0.5, y - TOKEN_SIZE - 150.0)
		world.add_child(token)
		_tokens.append(token)
		var bob: Tween = create_tween().set_loops()
		bob.tween_property(token, "position:y", token.position.y - 16.0, 0.6).set_trans(Tween.TRANS_SINE)
		bob.tween_property(token, "position:y", token.position.y, 0.6).set_trans(Tween.TRANS_SINE)
		token.tree_exiting.connect(bob.kill)


func _physics_process(delta: float) -> void:
	if not _playing or finished:
		return
	var dir: float = test_dir
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir += 1.0
	var center_x: float = arusha.position.x + arusha.size.x * 0.5
	if _finger_x >= 0.0:
		# glid mot fingret: full fart långt bort, mjuk inbromsning nära
		dir = clampf((_finger_x - center_x) / 90.0, -1.0, 1.0)
	dir = clampf(dir, -1.0, 1.0)
	left_button.modulate.a = 0.9 if dir < -0.2 else 0.45
	right_button.modulate.a = 0.9 if dir > 0.2 else 0.45
	if dir != 0.0:
		arusha.scale.x = signf(dir) * absf(arusha.scale.x)

	_vel.x = dir * MOVE_SPEED
	_vel.y += GRAVITY * delta
	var now: float = Time.get_ticks_msec() / 1000.0
	for p in _platforms:
		if p.has_meta("move_x"):
			var amp: float = float(p.get_meta("move_amp"))
			p.position.x = clampf(float(p.get_meta("move_x")) + sin(now * 1.3 * speed + float(p.get_meta("move_phase"))) * amp, 10.0, size.x - p.size.x - 10.0)
	var prev_feet: float = arusha.position.y + arusha.size.y
	arusha.position += _vel * delta
	var half: float = arusha.size.x * 0.5
	arusha.position.x = clampf(arusha.position.x, -half * 0.5, size.x - half * 1.5)
	var cx: float = arusha.position.x + half
	var feet: float = arusha.position.y + arusha.size.y

	if _vel.y > 0.0:
		for p in _platforms:
			var top: float = p.position.y
			if prev_feet <= top + 10.0 and feet >= top and cx > p.position.x - LAND_MARGIN and cx < p.position.x + p.size.x + LAND_MARGIN:
				arusha.position.y = top - arusha.size.y
				_vel.y = JUMP_VELOCITY
				_squash()
				break

	# säkerhetsmattan längst ner i bild: studsa upp igen
	var view_bottom: float = -world.position.y + size.y
	if arusha.position.y + arusha.size.y > view_bottom - MAT_HEIGHT and _vel.y > 0.0:
		arusha.position.y = view_bottom - MAT_HEIGHT - arusha.size.y
		_vel.y = MAT_BOUNCE
		_squash()
		_pop(mat)
		AudioManager.play_sfx("whoosh")
		_float_text("Hop!", Vector2(cx, size.y - MAT_HEIGHT - 120.0), Color("ffd166"))

	# kameran följer uppåt
	var screen_y: float = arusha.position.y + world.position.y
	if screen_y < size.y * 0.42:
		world.position.y += size.y * 0.42 - screen_y
	while _highest_y > -world.position.y - 300.0:
		_spawn_row()
	_cleanup(view_bottom)
	_ensure_needed_token(view_bottom, delta)

	var center: Vector2 = arusha.position + arusha.size * 0.5
	var needed: String = expected_text()
	for token in _tokens.duplicate():
		var t: Control = token
		var tc: Vector2 = t.position + Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
		var dist: float = tc.distance_to(center)
		# magnet: rätt bokstav dras mot Arusha när hon är nära
		if str(t.get_meta("text")) == needed and dist < MAGNET_DISTANCE - 55.0 * float(round_index):
			t.position += (center - tc).normalized() * minf(dist, 520.0 * delta)
			tc = t.position + Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
			dist = tc.distance_to(center)
		if dist < PICKUP_DISTANCE:
			_collect(t, tc)


func _collect(token: Control, world_center: Vector2) -> void:
	_tokens.erase(token)
	var screen_pos: Vector2 = world_center + world.position
	var ok: bool = _handle_item(str(token.get_meta("text")), str(token.get_meta("kind")), screen_pos)
	var tw: Tween = create_tween().set_parallel(true)
	if ok:
		token.pivot_offset = Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
		tw.tween_property(token, "scale", Vector2(1.6, 1.6), 0.2)
		tw.tween_property(token, "modulate:a", 0.0, 0.25)
	else:
		Fx.wiggle(arusha)  # rotation – en sidoskakning skulle slåss mot fingerstyrningen
		tw.tween_property(token, "position:y", token.position.y - 200.0, 0.4)
		tw.tween_property(token, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(token.queue_free)


func _squash() -> void:
	var sx: float = signf(arusha.scale.x) if arusha.scale.x != 0.0 else 1.0
	arusha.pivot_offset = Vector2(arusha.size.x * 0.5, arusha.size.y)
	var tw: Tween = create_tween()
	tw.tween_property(arusha, "scale", Vector2(1.2 * sx, 0.8), 0.06)
	tw.tween_property(arusha, "scale", Vector2(sx, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Det ska alltid finnas en rätt bokstav inom räckhåll. Annars (bokstaven missad, ny bokstav i ordet,
## eller Arusha studsar på mattan utan att klättra) läggs en ovanför en plattform strax över henne.
func _ensure_needed_token(view_bottom: float, delta: float) -> void:
	var needed: String = expected_text()
	if needed == "":
		return
	var feet: float = arusha.position.y + arusha.size.y
	var view_top: float = -world.position.y
	# finns rätt bokstav någonstans framför (även en bit ovanför skärmen) behövs ingen hjälp
	for t in _tokens:
		if str(t.get_meta("text")) == needed and t.position.y > view_top - 1400.0 and t.position.y < view_bottom - MAT_HEIGHT:
			_missing_time = 0.0
			return
	_missing_time += delta
	if _missing_time < 2.5:
		return
	# en plattform en–två rader upp (inte direkt framför näsan); annars närmaste nåbara
	var best: Control = null
	var fallback: Control = null
	for p in _platforms:
		if p.has_meta("move_x") or p.position.y <= view_top + 120.0:
			continue
		var rise: float = feet - p.position.y
		if rise > 330.0 and rise < 650.0 and (best == null or p.position.y < best.position.y):
			best = p
		elif rise > 60.0 and rise < 650.0 and (fallback == null or p.position.y > fallback.position.y):
			fallback = p
	if best == null:
		best = fallback
	if best == null:
		return
	_missing_time = 0.0
	var token: Control = _make_token({"text": needed, "kind": "letter"})
	token.position = Vector2(best.position.x + best.size.x * 0.5 - TOKEN_SIZE * 0.5, best.position.y - TOKEN_SIZE - 150.0)
	world.add_child(token)
	_tokens.append(token)
	token.pivot_offset = Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
	token.scale = Vector2.ZERO
	token.create_tween().tween_property(token, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cleanup(view_bottom: float) -> void:
	for p in _platforms.duplicate():
		var plat: Control = p
		if plat.position.y > view_bottom + 200.0:
			_platforms.erase(plat)
			plat.queue_free()
	for t in _tokens.duplicate():
		var tok: Control = t
		if tok.position.y > view_bottom + 200.0:
			_tokens.erase(tok)
			tok.queue_free()


func _input(event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		_finger_x = touch.position.x if touch.pressed else -1.0
	elif event is InputEventScreenDrag:
		_finger_x = (event as InputEventScreenDrag).position.x
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_finger_x = (event as InputEventMouseMotion).position.x
