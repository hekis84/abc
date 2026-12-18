extends OverlayScreen
## 📒 Albumi – klistermärken: varje klarad station ger sina fyra ord som bilder.


func _ready() -> void:
	var letters: Array[Dictionary] = LevelManager.all_letters()
	var have: int = 0
	for e in letters:
		if LevelManager.get_station_stars(int(e["station"])) > 0:
			have += 1
	build("Albumi im", Color("ffb3c6"), Color("ffe5ec"))
	var count: Label = UiKit.label("📒 %d / %d ngjitëse" % [have, letters.size()], 48, Color.WHITE, Color("c9184a"), 14)
	body.add_child(count)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(grid)
	for e in letters:
		grid.add_child(_sticker(e, LevelManager.get_station_stars(int(e["station"])) > 0))


func _sticker(entry: Dictionary, collected: bool) -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 330)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var color: Color = entry.get("color", Color("ffd166"))
	var bg: Color = Color.WHITE if collected else Color(1, 1, 1, 0.45)
	var sb: StyleBoxFlat = UiKit.flat(bg, 36, 10, color.darkened(0.2) if collected else Color("d7c3cb"), 14.0)
	card.add_theme_stylebox_override("panel", sb)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(box)
	var pic: TextureRect = TextureRect.new()
	var path: String = str(entry.get("image_path", ""))
	if ResourceLoader.exists(path):
		pic.texture = load(path) as Texture2D
	pic.custom_minimum_size = Vector2(0, 190)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(pic)
	if collected:
		box.add_child(UiKit.label(str(entry["word_al"]), 44, UiKit.TEXT))
		box.add_child(UiKit.label(str(entry["letter"]), 34, color.darkened(0.35)))
	else:
		pic.modulate = Color(0.1, 0.1, 0.15, 0.25)
		box.add_child(UiKit.label("?", 54, Color("b08a97")))
		box.add_child(UiKit.label("Stacioni %d" % (int(entry["station"]) + 1), 28, Color("b08a97")))
	return card
