extends MiniGameBase
## Minispel 4a – "Kap shkronjat": dra korgen (med Arusha) i sidled och fånga rätt bokstäver.

const FALL_SPEED: float = 300.0
const CATCH_HALF_WIDTH: float = 120.0

@onready var playfield: Control = %Playfield
@onready var basket: Control = %Basket

var _tokens: Array[Control] = []
var _spawn_timer: float = 0.4
var _target_x: float = 540.0
var _playing: bool = false


func _verb() -> String:
	return "Kap"


func _begin() -> void:
	_make_background(Color("7fd0ff"), Color("c9f5b8"))
	await get_tree().process_frame
	_target_x = size.x * 0.5
	ArushaAvatar.dress($Basket/Bear, LevelManager.equipped)
	_playing = true


func _process(delta: float) -> void:
	if not _playing:
		return
	basket.position = Vector2(_target_x - basket.size.x * 0.5, size.y - basket.size.y - 50.0)
	if finished:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and not _round_pause:
		_spawn()
		# senare omgångar: tätare
		_spawn_timer = randf_range(0.85, 1.25) / speed * lerpf(1.0, 0.78, difficulty())
	var catch_y: float = basket.position.y + 70.0
	var basket_center: float = basket.position.x + basket.size.x * 0.5
	for token in _tokens.duplicate():
		var t: Control = token
		var sway: float = float(t.get_meta("sway"))
		t.position.y += FALL_SPEED * speed * delta
		t.position.x += sin(t.position.y * 0.01 + sway) * 40.0 * delta
		t.rotation = sin(t.position.y * 0.008 + sway) * 0.15
		var center: Vector2 = t.position + Vector2(TOKEN_SIZE, TOKEN_SIZE) * 0.5
		if center.y >= catch_y and center.y <= catch_y + 110.0 and absf(center.x - basket_center) < CATCH_HALF_WIDTH - 18.0 * round_index:
			_catch(t, center)
		elif t.position.y > size.y + 20.0:
			_tokens.erase(t)
			t.queue_free()


## Ny omgång: bokstäverna som redan faller hör till den gamla bokstaven – blås bort dem.
func _on_new_round() -> void:
	for t in _tokens:
		var tw: Tween = t.create_tween().set_parallel(true)
		tw.tween_property(t, "scale", Vector2.ZERO, 0.25)
		tw.tween_property(t, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(t.queue_free)
	_tokens.clear()
	_spawn_timer = 1.4


func _spawn() -> void:
	var item: Dictionary = _pick_item()
	var token: Control = _make_token(item)
	token.position = Vector2(randf_range(30.0, size.x - TOKEN_SIZE - 30.0), 340.0)
	token.set_meta("sway", randf() * TAU)
	token.scale = Vector2.ZERO
	playfield.add_child(token)
	_tokens.append(token)
	create_tween().tween_property(token, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _catch(token: Control, center: Vector2) -> void:
	_tokens.erase(token)
	var ok: bool = _handle_item(str(token.get_meta("text")), str(token.get_meta("kind")), center)
	var tw: Tween = create_tween().set_parallel(true)
	if ok:
		tw.tween_property(token, "scale", Vector2(0.2, 0.2), 0.2)
		tw.tween_property(token, "position:y", token.position.y + 60.0, 0.2)
		_pop(basket)
	else:
		Fx.wiggle(basket)  # rotation – korgen följer fingret i sidled
		tw.tween_property(token, "position", token.position + Vector2(randf_range(-160.0, 160.0), -180.0), 0.35)
		tw.tween_property(token, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(token.queue_free)


func _input(event: InputEvent) -> void:
	if not _playing or finished:
		return
	var x: float = -1.0
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		x = (event as InputEventScreenTouch).position.x
	elif event is InputEventScreenDrag:
		x = (event as InputEventScreenDrag).position.x
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		x = (event as InputEventMouseMotion).position.x
	if x >= 0.0:
		var half: float = basket.size.x * 0.5
		_target_x = clampf(x, half, size.x - half)
