extends OverlayScreen
## 📒 Albumi – medaljer överst, sedan klistermärken: varje klarad station ger sina fyra ord som bilder.


func _ready() -> void:
	var letters: Array[Dictionary] = LevelManager.all_letters()
	var have: int = 0
	for e in letters:
		if LevelManager.get_station_stars(int(e["station"])) > 0:
			have += 1
	build("Albumi im", Color("ffb3c6"), Color("ffe5ec"))
	_build_medals()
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


func _build_medals() -> void:
	LevelManager.check_medals()
	var got: int = LevelManager.medals.size()
	var head: Label = UiKit.label("🏅 Medaljet  %d / %d" % [got, Medals.LIST.size()], 48, Color.WHITE, Color("b07d00"), 14)
	head.name = "MedalCount"
	body.add_child(head)
	var grid: GridContainer = GridContainer.new()
	grid.name = "MedalGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(grid)
	# upplåsta först, sedan de som är närmast att låsas upp
	var order: Array = Medals.LIST.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ua: bool = LevelManager.medals.has(str(a["id"]))
		var ub: bool = LevelManager.medals.has(str(b["id"]))
		if ua != ub:
			return ua
		return float(LevelManager.medal_progress(a)) / LevelManager.medal_goal(a) > float(LevelManager.medal_progress(b)) / LevelManager.medal_goal(b))
	for m in order:
		grid.add_child(_medal(m))
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	body.add_child(gap)


func _medal(m: Dictionary) -> Control:
	var unlocked: bool = LevelManager.medals.has(str(m["id"]))
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 300)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg: Color = Color("fff8e1") if unlocked else Color(1, 1, 1, 0.5)
	card.add_theme_stylebox_override("panel", UiKit.flat(bg, 36, 10, Color("e0a100") if unlocked else Color("d7c3cb"), 12.0))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var icon: Label = UiKit.label(str(m["icon"]), 96)
	if not unlocked:
		icon.modulate = Color(0.2, 0.2, 0.25, 0.35)
	box.add_child(icon)
	var name_label: Label = UiKit.label(str(m["name"]), 32, UiKit.TEXT if unlocked else Color("8d7f86"))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)
	if unlocked:
		box.add_child(UiKit.label("✔", 30, Color("2bb673")))
	else:
		var p: int = mini(LevelManager.medal_progress(m), LevelManager.medal_goal(m))
		var hint: Label = UiKit.label(str(m["desc"]) + ("\n%d / %d" % [p, LevelManager.medal_goal(m)] if LevelManager.medal_goal(m) > 1 else ""), 24, Color("8d7f86"))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hint)
	return card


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
