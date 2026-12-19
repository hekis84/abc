extends OverlayScreen
## 🎮 Lojëra – spela minispelen igen med bokstäverna från en klarad station, plus Kujtesa (memory).
## Varje spel ger stjärnor som vanligt (de används i Arushas garderob).

const GAMES: Array = [
	{"type": "catch", "icon": "res://images/games/basket.png", "name": "Kap shkronjat", "hint": "Kap me shportë", "color": "2bb673"},
	{"type": "slice", "icon": "🍉", "name": "Prit shkronjat", "hint": "Prit me gisht", "color": "e63946"},
	{"type": "jump", "icon": "🐻", "name": "Kërcimi", "hint": "Kërce me Arushën", "color": "3a86ff"},
	{"type": "memory", "icon": "🃏", "name": "Kujtesa", "hint": "Gjej çiftet", "color": "ff8c42"},
	{"type": "fish", "icon": "🎣", "name": "Peshkimi", "hint": "Kap peshkun e duhur", "color": "0096c7"},
	{"type": "boss", "icon": "👑", "name": "Sfida", "hint": "Fito kurorën!", "color": "7b2cbf"},
]
const SCENES: Dictionary = {
	"catch": "res://scenes/CatchGame.tscn",
	"slice": "res://scenes/SliceGame.tscn",
	"jump": "res://scenes/ArushaGame.tscn",
	"memory": "res://scenes/MemoryGame.tscn",
	"fish": "res://scenes/FishGame.tscn",
	"boss": "res://scenes/BossGame.tscn",
}

var selected_station: int = -1
var _stars_label: Label
var _station_grid: GridContainer
var _game_grid: GridContainer
var _game: MiniGameBase
var _toast: Label


func _ready() -> void:
	build("Lojëra", Color("80ed99"), Color("e9ffe9"))
	var done: Array[int] = LevelManager.completed_stations()
	if not done.is_empty():
		selected_station = done[done.size() - 1]
	_stars_label = UiKit.label("", 46, Color.WHITE, Color("1b4332"), 12)
	_stars_label.add_theme_stylebox_override("normal", UiKit.flat(Color(0.1, 0.45, 0.25, 0.85), 34, 0, Color.TRANSPARENT, 12.0))
	_stars_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(_stars_label)
	_update_stars()

	if done.is_empty():
		var info: Label = UiKit.label("🔒 Mbaro stacionin e parë në hartë\npër të luajtur këtu!", 50, UiKit.TEXT)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(0, 300)
		body.add_child(info)

	body.add_child(_section("1. Zgjidh stacionin"))
	_station_grid = GridContainer.new()
	_station_grid.columns = 5
	_station_grid.add_theme_constant_override("h_separation", 14)
	_station_grid.add_theme_constant_override("v_separation", 14)
	_station_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(_station_grid)
	_build_stations()

	body.add_child(_section("2. Zgjidh lojën"))
	_game_grid = GridContainer.new()
	_game_grid.columns = 2
	_game_grid.add_theme_constant_override("h_separation", 22)
	_game_grid.add_theme_constant_override("v_separation", 22)
	_game_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_game_grid)
	for g in GAMES:
		_game_grid.add_child(_game_tile(g, not done.is_empty()))

	_toast = UiKit.label("", 64, Color("ffd166"), Color("1d3557"), 22)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toast.visible = false
	add_child(_toast)


func _section(text: String) -> Label:
	var l: Label = UiKit.label(text, 46, Color("1b4332"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(0, 70)
	return l


func _update_stars() -> void:
	_stars_label.text = "⭐ %d     🎮 %d" % [LevelManager.collected_stars, LevelManager.games_played]


func _build_stations() -> void:
	for c in _station_grid.get_children():
		_station_grid.remove_child(c)
		c.queue_free()
	for i in LevelManager.stations.size():
		var st: Dictionary = LevelManager.get_station(i)
		var open: bool = LevelManager.completed_stations().has(i)
		var color: Color = st.get("color", Color("3a86ff")) if open else Color("b8c2cc")
		var b: Button = UiKit.button("", color, Color.WHITE, 30, Vector2(186, 160))
		b.name = "Station%d" % i
		b.disabled = not open
		var box: VBoxContainer = VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)
		box.add_child(UiKit.label(str(st.get("emoji", "⭐")) if open else "🔒", 62))
		box.add_child(UiKit.label("%d%s" % [i + 1, " 👑" if LevelManager.has_crown(i) else ""], 32, Color.WHITE, color.darkened(0.45), 8))
		if i == selected_station:
			var ring: Panel = Panel.new()
			ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ring.offset_left = -8.0
			ring.offset_top = -8.0
			ring.offset_right = 8.0
			ring.offset_bottom = 8.0
			var sb: StyleBoxFlat = UiKit.flat(Color.TRANSPARENT, 42, 0, Color.TRANSPARENT, 0.0)
			sb.border_color = Color("ffd166")
			sb.set_border_width_all(10)
			ring.add_theme_stylebox_override("panel", sb)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ring)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("tap")
			selected_station = i
			_build_stations())
		_station_grid.add_child(b)


func _game_tile(g: Dictionary, enabled: bool) -> Button:
	var color: Color = Color(str(g["color"]))
	var b: Button = UiKit.button("", color, Color.WHITE, 30, Vector2(0, 300))
	b.name = "Game_" + str(g["type"])
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not enabled
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var icon: String = str(g["icon"])
	if icon.begins_with("res://") and ResourceLoader.exists(icon):
		var pic: TextureRect = TextureRect.new()
		pic.texture = load(icon) as Texture2D
		pic.custom_minimum_size = Vector2(0, 150)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
	else:
		box.add_child(UiKit.label(icon, 120))
	box.add_child(UiKit.label(str(g["name"]), 50, Color.WHITE, color.darkened(0.45), 12))
	box.add_child(UiKit.label(str(g["hint"]), 32, Color(1, 1, 1, 0.92)))
	b.pressed.connect(play.bind(str(g["type"])))
	return b


## Bygger reglerna för ett spel med vald stations bokstäver.
func config_for(type: String, station: int) -> Dictionary:
	var st: Dictionary = LevelManager.get_station(station)
	var own: Dictionary = st.get("mini_game", {})
	var letters: Array[Dictionary] = LevelManager.get_letters(station)
	if type == "memory":
		return LevelManager.game_config(station, {"type": "memory", "mode": "letter", "goal": 4}, 3)
	if type == "boss":
		return LevelManager.boss_config(station)
	# stationens eget spel med sina regler (t.ex. ordläge) varannan gång, annars en slumpad bokstav
	if str(own.get("type", "")) == type and randf() < 0.5:
		return LevelManager.game_config(station, own, 3)
	var target: String = str(letters[randi() % letters.size()]["letter"]) if not letters.is_empty() else "A"
	return LevelManager.game_config(station, {
		"type": type,
		"mode": "letter",
		"target": target,
		"goal": 5,
		"speed": 0.95,
		"fruits": own.get("fruits", ["🍎", "🍓"]),
	}, 3)


## Kujtesa: stationens bokstäver först, fylls på till 12 med andra inlärda bokstäver (tre omgångar: 4, 6, 8 par).
func memory_letters(station: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(LevelManager.get_letters(station))
	var extra: Array[Dictionary] = []
	for i in LevelManager.completed_stations():
		if i != station:
			extra.append_array(LevelManager.get_letters(i))
	extra.shuffle()
	for e in extra:
		if out.size() >= 12:
			break
		out.append(e)
	return out


func play(type: String) -> void:
	if selected_station < 0 or _game != null:
		return
	var path: String = str(SCENES.get(type, ""))
	var scene: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene == null:
		return
	AudioManager.play_sfx("whoosh")
	_game = scene.instantiate() as MiniGameBase
	if _game == null:
		return
	add_child(_game)
	_game.game_finished.connect(_on_game_finished)
	_game.game_exited.connect(_end_game)
	var letters: Array[Dictionary] = memory_letters(selected_station) if type == "memory" else LevelManager.get_letters(selected_station)
	_game.start(config_for(type, selected_station), letters)


func _on_game_finished(stars: int, _score: int) -> void:
	if _game != null and _game.get_script() == load("res://scripts/boss_game.gd") and stars > 0:
		LevelManager.set_crown(selected_station)
	LevelManager.add_collected_stars(stars)
	LevelManager.record_game_played()
	_end_game()
	_update_stars()
	_show_toast("+%d ⭐" % stars)


func _end_game() -> void:
	if _game != null and is_instance_valid(_game):
		_game.queue_free()
	_game = null


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.pivot_offset = _toast.size * 0.5
	_toast.scale = Vector2(0.4, 0.4)
	_toast.modulate.a = 1.0
	var tw: Tween = _toast.create_tween()
	tw.tween_property(_toast, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.0)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: _toast.visible = false)
	Fx.confetti(self, Vector2(size.x * 0.5, size.y * 0.5), 40)


## Bakåt (knapp eller Android-bakåt): stänger först ett pågående spel, sedan skärmen.
func close() -> void:
	if _game != null and is_instance_valid(_game):
		AudioManager.play_sfx("tap")
		_end_game()
		return
	super.close()
