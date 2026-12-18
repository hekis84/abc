extends OverlayScreen
## 🐻 Garderoba e Arushës – köp och ta på saker för stjärnor.

var _bear: TextureRect
var _stars_label: Label
var _grid: GridContainer


func _ready() -> void:
	build("Garderoba e Arushës", Color("bde0fe"), Color("e7f5ff"))
	_stars_label = UiKit.label("", 50, Color.WHITE, Color("1d3557"), 14)
	body.add_child(_stars_label)
	var stage: CenterContainer = CenterContainer.new()
	stage.custom_minimum_size = Vector2(0, 520)
	body.add_child(stage)
	var circle: PanelContainer = PanelContainer.new()
	circle.custom_minimum_size = Vector2(480, 480)
	circle.add_theme_stylebox_override("panel", UiKit.flat(Color(1, 1, 1, 0.85), 240, 12, Color("a9d6ff"), 0.0))
	stage.add_child(circle)
	var holder: CenterContainer = CenterContainer.new()
	circle.add_child(holder)
	_bear = TextureRect.new()
	_bear.texture = load("res://images/games/bear.png") as Texture2D
	_bear.custom_minimum_size = Vector2(320, 320)
	_bear.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bear.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	holder.add_child(_bear)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 18)
	body.add_child(_grid)
	_refresh()


func _refresh() -> void:
	_stars_label.text = "⭐ %d yje" % LevelManager.collected_stars
	ArushaAvatar.dress(_bear, LevelManager.equipped)
	for c in _grid.get_children():
		c.queue_free()
	for it in ArushaAvatar.ITEMS:
		_grid.add_child(_item_button(it))


func _item_button(it: Dictionary) -> Button:
	var id: String = str(it["id"])
	var owned: bool = LevelManager.owned_items.has(id)
	var worn: bool = LevelManager.equipped.get(str(it["slot"]), "") == id
	var price: int = int(it["price"])
	var caption: String
	var bg: Color
	if worn:
		caption = "Hiq"
		bg = UiKit.GREEN
	elif owned:
		caption = "Vish"
		bg = UiKit.BLUE
	else:
		caption = "⭐ %d" % price
		bg = UiKit.YELLOW if LevelManager.collected_stars >= price else Color("c9d1dc")
	var b: Button = UiKit.button("", bg, Color.WHITE, 40, Vector2(0, 230))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	box.add_child(UiKit.label(str(it["emoji"]), 96))
	box.add_child(UiKit.label(str(it["name"]), 36, Color.WHITE, bg.darkened(0.4), 8))
	box.add_child(UiKit.label(caption, 40, Color.WHITE, bg.darkened(0.4), 10))
	b.pressed.connect(_on_item.bind(it, b))
	return b


func _on_item(it: Dictionary, b: Button) -> void:
	var id: String = str(it["id"])
	if not LevelManager.owned_items.has(id):
		if not LevelManager.buy_item(id, int(it["price"])):
			AudioManager.play_sfx("wrong")
			UiKit.shake(b)
			_stars_label.text = "Të duhen edhe %d yje!" % (int(it["price"]) - LevelManager.collected_stars)
			return
		AudioManager.play_sfx("win")
	else:
		AudioManager.play_sfx("pop")
	LevelManager.equip(str(it["slot"]), id)
	_refresh()
	UiKit.pop(_bear, 1.15)
